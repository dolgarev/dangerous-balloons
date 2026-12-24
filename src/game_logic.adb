with Settings;  use Settings;
with Maze;      use Maze;
with Game_State; use Game_State;
with Ada.Calendar; use Ada.Calendar;

package body Game_Logic is

   function Player_Can_Enter (R, C : Integer) return Boolean is
   begin
      return Maze.In_Bounds (R, C)
        and then Grid (R, C) /= Maze.Wall
        and then Grid (R, C) /= Maze.Brick;
   end Player_Can_Enter;

   function Balloon_Can_Enter (R, C : Integer) return Boolean is
   begin
      return Maze.In_Bounds (R, C)
        and then (Grid (R, C) = Maze.Empty
                  or else Grid (R, C) = Maze.Item_Life
                  or else Grid (R, C) = Maze.Item_Score);
   end Balloon_Can_Enter;

   procedure Advance_To_Next_Level is
   begin
      Current_Level := Current_Level + 1;
      if Current_Level > Settings.Max_Levels then
         Victory_Screen := True;
      else
         Reset_Level (New_Layout => True);
      end if;
   end Advance_To_Next_Level;

   procedure Request_Level_Change (Change : Pending_Level_Change_Kind) is
   begin
      if Pending_Level_Change = No_Pending_Change then
         Pending_Level_Change := Change;
      end if;
   end Request_Level_Change;

   procedure Apply_Pending_Level_Change is
      Change : constant Pending_Level_Change_Kind := Pending_Level_Change;
   begin
      Pending_Level_Change := No_Pending_Change;
      case Change is
         when No_Pending_Change =>
            null;
         when Advance_Level =>
            Advance_To_Next_Level;
         when Retry_Level =>
            Reset_Level (New_Layout => False);
      end case;
   end Apply_Pending_Level_Change;

   procedure Spawn_Balloons is
      type Cell_Position is record
         Row : Integer;
         Col : Integer;
      end record;
      type Cell_Position_Array is
        array (1 .. Maze.Max_Rows * Maze.Max_Cols) of Cell_Position;

      Candidates      : Cell_Position_Array;
      Candidate_Count : Natural := 0;
      Spawn_Count     : Integer;
      Max_Spawn       : constant Integer :=
        (Settings.Initial_Balloons - 1) + Current_Level;
      Pick            : Positive;
      Chosen          : Cell_Position;

      function Random_Index (Limit : Positive) return Positive is
         Value : constant Integer :=
           (abs (Rand_Int.Random (Gen)) - 1) * 100
           + (abs (Rand_Int.Random (Gen)) - 1);
      begin
         return (Value mod Limit) + 1;
      end Random_Index;
   begin
      for I in Balloons'Range loop
         Balloons (I) :=
           (Active => False, Row => 0, Col => 0,
            Dir_R => 0, Dir_C => 0, Death_Tick => 0);
      end loop;

      for R in 1 .. Maze.Max_Rows loop
         for C in 1 .. Maze.Max_Cols loop
            if Grid (R, C) = Maze.Empty and then ((R > 4) or (C > 4)) then
               Candidate_Count := Candidate_Count + 1;
               Candidates (Candidate_Count) := (Row => R, Col => C);
            end if;
         end loop;
      end loop;

      Spawn_Count := Max_Spawn;
      if Spawn_Count > Balloons'Length then
         Spawn_Count := Balloons'Length;
      end if;
      if Spawn_Count > Candidate_Count then
         Spawn_Count := Candidate_Count;
      end if;

      for I in 1 .. Spawn_Count loop
         Pick := Random_Index (Candidate_Count - I + 1);
         Chosen := Candidates (Pick);
         Candidates (Pick) := Candidates (Candidate_Count - I + 1);
         Balloons (I).Active     := True;
         Balloons (I).Row        := Chosen.Row;
         Balloons (I).Col        := Chosen.Col;
         Balloons (I).Dir_R      := 0;
         Balloons (I).Dir_C      := 0;
         Balloons (I).Death_Tick := 0;
      end loop;
   end Spawn_Balloons;

   procedure Reset_Level (New_Layout : Boolean := True) is
   begin
      Pending_Level_Change := No_Pending_Change;
      Player_Dead       := False;
      Player_Death_Tick := 0;

      if New_Layout then
         Maze.Generate (Grid, Rand_Int.Random (Gen));
         Spawn_Balloons;
         Level_Backup   := Grid;
         Balloon_Backup := Balloons;
      else
         Grid     := Level_Backup;
         Balloons := Balloon_Backup;
      end if;

      Player_Row := 2;
      Player_Col := 2;
      for I in Bombs'Range loop
         Bombs (I).Active         := False;
         Bombs (I).Explosion_Tick := 0;
      end loop;
      Global_Balloon_Mode := Friendly;
      Mode_Timer          := 0;
      Balloon_Tick        := 0;
      Next_Tick           := Clock + 0.1;
   end Reset_Level;

   procedure Reset_Game_State (Keep_Level : Boolean) is
   begin
      Score          := 0;
      Lives          := Settings.Initial_Lives;
      if not Keep_Level then
         Current_Level := Settings.Initial_Level;
      end if;
      Victory_Screen := False;
      Quit_Requested := False;
      Reset_Level (New_Layout => True);
   end Reset_Game_State;

   procedure Reset_Game (Seed : Integer; Keep_Level : Boolean := False) is
   begin
      Rand_Int.Reset (Gen, Seed);
      Reset_Game_State (Keep_Level);
   end Reset_Game;

   procedure Reset_Game (Keep_Level : Boolean := False) is
   begin
      Rand_Int.Reset (Gen);
      Reset_Game_State (Keep_Level);
   end Reset_Game;

   procedure Lose_Life is
   begin
      if not Player_Dead then
         Player_Dead       := True;
         Player_Death_Tick := Player_Death_Ticks;
         if (Lives > 0) then
            Lives := Lives - 1;
         end if;
      end if;
   end Lose_Life;

   procedure Move_Player (Dir : Direction) is
      Target_Row : Integer := Player_Row;
      Target_Col : Integer := Player_Col;
   begin
      case Dir is
         when Up => Target_Row := Player_Row - 1;
         when Down => Target_Row := Player_Row + 1;
         when Left => Target_Col := Player_Col - 1;
         when Right => Target_Col := Player_Col + 1;
      end case;

      if Player_Can_Enter (Target_Row, Target_Col) then
         Player_Row := Target_Row;
         Player_Col := Target_Col;
         Handle_Player_Collision;
         for I in Balloons'Range loop
            if Balloons (I).Active
              and then (Balloons (I).Death_Tick = 0)
              and then (Balloons (I).Row = Player_Row)
              and then (Balloons (I).Col = Player_Col)
            then
               Lose_Life;
            end if;
         end loop;
         Apply_Pending_Level_Change;
      end if;
   end Move_Player;

   procedure Place_Bomb is
   begin
      for I in Bombs'Range loop
         if not Bombs (I).Active then
            declare
               Exists : Boolean := False;
            begin
               for J in Bombs'Range loop
                  if Bombs (J).Active
                    and then (Bombs (J).Row = Player_Row)
                    and then (Bombs (J).Col = Player_Col)
                  then
                     Exists := True;
                  end if;
               end loop;
               if not Exists then
                  Bombs (I).Active         := True;
                  Bombs (I).Row            := Player_Row;
                  Bombs (I).Col            := Player_Col;
                  Bombs (I).Timer          := Settings.Bomb_Timer_Sec;
                  Bombs (I).Explosion_Tick := 0;
               end if;
            end;
            exit;
         end if;
      end loop;
   end Place_Bomb;

   procedure Update_Balloon_Mode is
   begin
      Mode_Timer := Mode_Timer + 1;
      if Mode_Timer >= Settings.Mode_Switch_Sec then
         Mode_Timer := 0;
         if Global_Balloon_Mode = Friendly then
            Global_Balloon_Mode := Hostile;
         else
            Global_Balloon_Mode := Friendly;
         end if;
      end if;
   end Update_Balloon_Mode;

   procedure Update_Bomb_Timers is
   begin
      for I in Bombs'Range loop
         if Bombs (I).Active and then (Bombs (I).Explosion_Tick = 0) then
            Bombs (I).Timer := Bombs (I).Timer - 1;
            if Bombs (I).Timer <= 0 then
               Explode_Bomb (I);
            end if;
         end if;
      end loop;
   end Update_Bomb_Timers;

   procedure Update_Explosions is
   begin
      for I in Bombs'Range loop
         if Bombs (I).Active and then (Bombs (I).Explosion_Tick > 0) then
            Bombs (I).Explosion_Tick := Bombs (I).Explosion_Tick - 1;
            if Bombs (I).Explosion_Tick <= 0 then
               Bombs (I).Active := False;
               if not Player_Dead then
                  Check_Level_Cleared;
               end if;
            else
               Check_Explosion_Damage (I);
            end if;
         end if;
      end loop;
   end Update_Explosions;

   procedure Update_Balloon_Deaths is
   begin
      for I in Balloons'Range loop
         if Balloons (I).Active then
            if Balloons (I).Death_Tick > 0 then
               Balloons (I).Death_Tick := Balloons (I).Death_Tick - 1;
               if Balloons (I).Death_Tick <= 0 then
                  Balloons (I).Active := False;
                  if not Player_Dead then
                     Check_Level_Cleared;
                  end if;
               end if;
            end if;
         end if;
      end loop;
   end Update_Balloon_Deaths;

   procedure Update_Player_Death is
   begin
      if Player_Dead and then (Player_Death_Tick > 0) then
         Player_Death_Tick := Player_Death_Tick - 1;
         if (Player_Death_Tick = 0) and then (Lives > 0) then
            Request_Level_Change (Retry_Level);
         end if;
      end if;
   end Update_Player_Death;

   procedure Update_Balloon_Movement is
   begin
      Balloon_Tick := Balloon_Tick + 1;
      if Balloon_Tick >= Settings.Balloon_Move_Tick_Rate then
         Balloon_Tick := 0;
         Move_Balloons;
      end if;
   end Update_Balloon_Movement;

   procedure Tick (Second_Elapsed : Boolean := False) is
   begin
      if Second_Elapsed then
         Update_Balloon_Mode;
         Update_Bomb_Timers;
      end if;

      Update_Explosions;
      Update_Balloon_Deaths;
      Update_Player_Death;
      Update_Balloon_Movement;
      Apply_Pending_Level_Change;
   end Tick;

   function Handle_Restart return Boolean is
   begin
      if Player_Dead and then (Player_Death_Tick = 0) then
         if Lives = 0 then
            return True;
         else
            Reset_Level (New_Layout => False);
         end if;
      elsif not Player_Dead then
         Reset_Level (New_Layout => False);
      end if;
      return False;
   end Handle_Restart;

   function Is_Game_Over return Boolean is
   begin
      return Player_Dead and then (Player_Death_Tick = 0) and then (Lives = 0);
   end Is_Game_Over;

   function Choose_Item return Maze.Cell_Type is
      Item_Roll : constant Integer :=
        (abs (Rand_Int.Random (Gen)) mod 100) + 1;
   begin
      if Item_Roll <= Settings.Item_Life_Prob then
         return Maze.Item_Life;
      elsif Item_Roll <=
        Settings.Item_Life_Prob + Settings.Item_Score_Prob
      then
         return Maze.Item_Score;
      else
         return Maze.Door;
      end if;
   end Choose_Item;

   procedure Destroy_Brick (R, C : Integer) is
      Roll : constant Integer :=
        (abs (Rand_Int.Random (Gen)) mod 100) + 1;
   begin
      Score := Score + Score_Brick;
      if Roll <= Settings.Item_Appear_Prob then
         Grid (R, C) := Choose_Item;
      else
         Grid (R, C) := Maze.Empty;
      end if;
   end Destroy_Brick;

   procedure Apply_Explosion_Terrain (TR, TC : Integer) is
   begin
      if not Maze.In_Bounds (TR, TC) then
         return;
      end if;

      if Grid (TR, TC) = Maze.Brick then
         Destroy_Brick (TR, TC);
      elsif Grid (TR, TC) = Maze.Item_Life
        or else Grid (TR, TC) = Maze.Item_Score
      then
         Grid (TR, TC) := Maze.Empty;
      end if;
   end Apply_Explosion_Terrain;

   procedure Apply_Explosion_Damage (TR, TC : Integer) is
   begin
      if not Maze.In_Bounds (TR, TC) then
         return;
      end if;
      if Grid (TR, TC) = Wall then
         return;
      end if;

      if (Player_Row = TR) and then (Player_Col = TC)
        and then (not Player_Dead)
      then
         Lose_Life;
      end if;

      for J in Balloons'Range loop
         if Balloons (J).Active
           and then (Balloons (J).Death_Tick = 0)
           and then (Balloons (J).Row = TR)
           and then (Balloons (J).Col = TC)
         then
            Balloons (J).Death_Tick := Settings.Balloon_Death_Ticks;
            if Global_Balloon_Mode = Friendly then
               Score := Score + Score_Balloon_F;
            else
               Score := Score + Score_Balloon_H;
            end if;
         end if;
      end loop;
   end Apply_Explosion_Damage;

   procedure Check_Explosion_Damage (B_Idx : Integer) is
      BR : constant Integer := Bombs (B_Idx).Row;
      BC : constant Integer := Bombs (B_Idx).Col;
   begin
      for Offset of Maze.Explosion_Offsets loop
         Apply_Explosion_Damage (BR + Offset.DR, BC + Offset.DC);
      end loop;
   end Check_Explosion_Damage;

   procedure Explode_Bomb (B_Idx : Integer) is
      BR : constant Integer := Bombs (B_Idx).Row;
      BC : constant Integer := Bombs (B_Idx).Col;
   begin
      Bombs (B_Idx).Explosion_Tick := Explosion_Duration_Ticks;
      for Offset of Maze.Explosion_Offsets loop
         Apply_Explosion_Terrain (BR + Offset.DR, BC + Offset.DC);
      end loop;
   end Explode_Bomb;

   procedure Move_Balloons is
      function Try_Move_Towards (B : in out Balloon_Rec) return Boolean is
         DR : Integer := 0;
         DC : Integer := 0;
      begin
         if Player_Dead then
            return False;
         end if;

         if Player_Row < B.Row then
            DR := -1;
         elsif Player_Row > B.Row then
            DR := 1;
         end if;

         if DR /= 0 and then Balloon_Can_Enter (B.Row + DR, B.Col) then
            B.Row := B.Row + DR;
            return True;
         end if;

         if Player_Col < B.Col then
            DC := -1;
         elsif Player_Col > B.Col then
            DC := 1;
         end if;

         if DC /= 0 and then Balloon_Can_Enter (B.Row, B.Col + DC) then
            B.Col := B.Col + DC;
            return True;
         end if;

         return False;
      end Try_Move_Towards;

      procedure Random_Move (B : in out Balloon_Rec) is
         Try_Dir : Integer;
      begin
         Try_Dir := (abs (Rand_Int.Random (Gen)) mod 4);

          if B.Dir_R /= 0 or B.Dir_C /= 0 then
             declare
                NR : constant Integer := B.Row + B.Dir_R;
                NC : constant Integer := B.Col + B.Dir_C;
             begin
                if Balloon_Can_Enter (NR, NC) then
                   if Rand_Int.Random (Gen) < 70 then
                      B.Row := NR;
                      B.Col := NC;
                      return;
                   end if;
                end if;
             end;
          end if;

         for I in 1 .. 4 loop
            declare
               D  : constant Integer := (Try_Dir + I) mod 4;
               TR : Integer          := B.Row;
               TC : Integer          := B.Col;
            begin
               if D = 0 then
                  TR := TR - 1;
               elsif D = 1 then
                  TR := TR + 1;
               elsif D = 2 then
                  TC := TC - 1;
               else
                  TC := TC + 1;
               end if;

                if Balloon_Can_Enter (TR, TC) then
                  B.Dir_R := TR - B.Row;
                  B.Dir_C := TC - B.Col;
                  B.Row   := TR;
                  B.Col   := TC;
                  return;
               end if;
            end;
         end loop;
      end Random_Move;

      procedure Handle_Balloon_Collision (R, C : Integer) is
      begin
         if Grid (R, C) = Maze.Item_Score then
            if Score > Settings.Score_Bonus_Points then
               Score := Score - Settings.Score_Bonus_Points;
            else
               Score := 0;
            end if;
         end if;
         if Grid (R, C) = Maze.Item_Life or Grid (R, C) = Maze.Item_Score then
            Grid (R, C) := Maze.Empty;
         end if;
      end Handle_Balloon_Collision;

   begin
      for I in Balloons'Range loop
         if Balloons (I).Active and then (Balloons (I).Death_Tick = 0) then
            if Global_Balloon_Mode = Hostile then
               if not Try_Move_Towards (Balloons (I)) then
                  Random_Move (Balloons (I));
               end if;
            else
               Random_Move (Balloons (I));
            end if;

            Handle_Balloon_Collision (Balloons (I).Row, Balloons (I).Col);

            if (Balloons (I).Row = Player_Row)
              and then (Balloons (I).Col = Player_Col)
              and then (not Player_Dead)
            then
               Lose_Life;
            end if;
         end if;
      end loop;
   end Move_Balloons;

   procedure Check_Level_Cleared is
      Any_Active : Boolean := False;
   begin
      if Player_Dead then
         return;
      end if;

      for I in Balloons'Range loop
         if Balloons (I).Active then
            Any_Active := True;
            exit;
         end if;
      end loop;

      if not Any_Active then
         Request_Level_Change (Advance_Level);
      end if;
   end Check_Level_Cleared;

   procedure Handle_Player_Collision is
   begin
      case Grid (Player_Row, Player_Col) is
         when Maze.Item_Life =>
            if Lives < Settings.Max_Lives_Limit then
               Lives := Lives + 1;
            else
               Score := Score + Settings.Score_Extra_Life;
            end if;
            Grid (Player_Row, Player_Col) := Maze.Empty;
         when Maze.Item_Score =>
            Score := Score + Settings.Score_Bonus_Points;
            Grid (Player_Row, Player_Col) := Maze.Empty;
          when Maze.Door =>
             Request_Level_Change (Advance_Level);
         when others =>
            null;
      end case;
   end Handle_Player_Collision;

end Game_Logic;
