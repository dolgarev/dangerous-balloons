with Settings;
with Maze; use type Maze.Cell_Type;
with Game_State; use Game_State;
with Game_Logic;
with Random_Utils;
with Test_Support;

procedure Test_Game_Rules is

   function Same_Balloons
     (Left, Right : Game_State.Balloon_Array) return Boolean
   is
   begin
      for I in Left'Range loop
         if Left (I).Active /= Right (I).Active
           or else Left (I).Row /= Right (I).Row
           or else Left (I).Col /= Right (I).Col
           or else Left (I).Dir_R /= Right (I).Dir_R
           or else Left (I).Dir_C /= Right (I).Dir_C
           or else Left (I).Death_Tick /= Right (I).Death_Tick
         then
            return False;
         end if;
      end loop;
      return True;
   end Same_Balloons;

   function Bombs_Cleared return Boolean is
   begin
      for I in Bombs'Range loop
         if Bombs (I).Active or else Bombs (I).Explosion_Tick /= 0 then
            return False;
         end if;
      end loop;
      return True;
   end Bombs_Cleared;

   procedure Prepare_Empty_Board (Seed : Integer) is
   begin
      Test_Support.Reset_With_Seed (Seed => Seed);
      Test_Support.Clear_Entities;
      Test_Support.Fill_Grid (Maze.Empty);
      Player_Row := 5;
      Player_Col := 5;
      Player_Dead := False;
      Player_Death_Tick := 0;
      Score := 0;
      Lives := Settings.Initial_Lives;
      Global_Balloon_Mode := Friendly;
      Mode_Timer := 0;
      Balloon_Tick := 0;
      Pending_Level_Change := No_Pending_Change;
   end Prepare_Empty_Board;

   procedure Test_Reset_Game_Clears_Runtime_State is
   begin
      Test_Support.Reset_With_Seed (42);

      Score := 321;
      Lives := 1;
      Current_Level := 4;
      Victory_Screen := True;
      Quit_Requested := True;
      Player_Row := 7;
      Player_Col := 9;
      Player_Dead := True;
      Player_Death_Tick := 15;
      Global_Balloon_Mode := Hostile;
      Mode_Timer := 5;
      Balloon_Tick := 6;
      Pending_Level_Change := Advance_Level;
      Bombs (1) :=
        (Active => True, Row => 3, Col => 4,
         Timer => 2, Explosion_Tick => 7);

      Test_Support.Reset_With_Seed (Seed => 42);

      Test_Support.Assert
        (Score = 0
           and then Lives = Settings.Initial_Lives
           and then Current_Level = Settings.Initial_Level
           and then not Victory_Screen
           and then not Quit_Requested,
         "Reset_Game resets score, lives, level, victory, and quit state");
      Test_Support.Assert
        (Player_Row = 2
           and then Player_Col = 2
           and then not Player_Dead
           and then Player_Death_Tick = 0,
         "Reset_Game resets player position and death state");
      Test_Support.Assert
        (Global_Balloon_Mode = Friendly
           and then Mode_Timer = 0
           and then Balloon_Tick = 0
           and then Pending_Level_Change = No_Pending_Change,
         "Reset_Game resets balloon mode, timers, and pending transition");
      Test_Support.Assert
        (Bombs_Cleared,
         "Reset_Game deactivates all bombs and clears explosions");
      Test_Support.Assert
        (Test_Support.Same_Grid (Grid, Level_Backup)
           and then Same_Balloons (Balloons, Balloon_Backup)
           and then Test_Support.Active_Balloon_Count > 0,
         "Reset_Game stores the new layout and balloons in backup");
   end Test_Reset_Game_Clears_Runtime_State;

   procedure Test_Reset_Game_Keep_Level is
   begin
      Test_Support.Reset_With_Seed (43);
      Current_Level := 4;
      Score := 99;
      Lives := 1;
      Victory_Screen := True;

      Test_Support.Reset_With_Seed (Seed => 43, Keep_Level => True);

      Test_Support.Assert
        (Current_Level = 4,
         "Reset_Game with Keep_Level preserves the current level");
      Test_Support.Assert
        (Score = 0
           and then Lives = Settings.Initial_Lives
           and then not Victory_Screen,
         "Reset_Game with Keep_Level resets progression state");
   end Test_Reset_Game_Keep_Level;

   procedure Test_Reset_Level_Restores_Backup is
      Expected_Grid     : Maze.Grid_Type;
      Expected_Balloons : Game_State.Balloon_Array;
   begin
      Test_Support.Reset_With_Seed (77);
      Expected_Grid := Level_Backup;
      Expected_Balloons := Balloon_Backup;

      Grid (2, 2) := Maze.Wall;
      Balloons (1).Active := not Balloons (1).Active;
      Balloons (1).Dir_R := 9;
      Balloons (1).Death_Tick := 5;
      Player_Row := 7;
      Player_Col := 8;
      Player_Dead := True;
      Player_Death_Tick := 12;
      Global_Balloon_Mode := Hostile;
      Mode_Timer := 5;
      Balloon_Tick := 6;
      Pending_Level_Change := Advance_Level;
      Bombs (1) :=
        (Active => True, Row => 3, Col => 4,
         Timer => 2, Explosion_Tick => 7);

      Game_Logic.Reset_Level (New_Layout => False);

      Test_Support.Assert
        (Test_Support.Same_Grid (Grid, Expected_Grid),
         "Reset_Level(New_Layout => False) restores Grid from backup");
      Test_Support.Assert
        (Same_Balloons (Balloons, Expected_Balloons),
         "Reset_Level(New_Layout => False) restores Balloons from backup");
      Test_Support.Assert
        (Player_Row = 2
           and then Player_Col = 2
           and then not Player_Dead
           and then Player_Death_Tick = 0,
         "Reset_Level resets player position and death state");
      Test_Support.Assert
        (Global_Balloon_Mode = Friendly
           and then Mode_Timer = 0
           and then Balloon_Tick = 0
           and then Pending_Level_Change = No_Pending_Change,
         "Reset_Level resets mode, timers, and pending transition");
      Test_Support.Assert
        (Bombs_Cleared,
         "Reset_Level deactivates all bombs and clears explosions");
   end Test_Reset_Level_Restores_Backup;

   procedure Test_Reset_Level_New_Layout_Refreshes_Backup is
   begin
      Test_Support.Reset_With_Seed (88);

      Test_Support.Fill_Grid (Maze.Wall);
      Level_Backup := Grid;
      Test_Support.Clear_Entities;
      Balloon_Backup := Balloons;

      Game_Logic.Reset_Level (New_Layout => True);

      Test_Support.Assert
        (Test_Support.Same_Grid (Grid, Level_Backup)
           and then Level_Backup (2, 2) = Maze.Empty
           and then Test_Support.Active_Balloon_Count > 0,
         "Reset_Level(New_Layout => True) refreshes Grid backup");
      Test_Support.Assert
        (Same_Balloons (Balloons, Balloon_Backup)
           and then Balloon_Backup (1).Active,
         "Reset_Level(New_Layout => True) refreshes Balloon backup");
   end Test_Reset_Level_New_Layout_Refreshes_Backup;

   procedure Test_Lose_Life is
   begin
      Prepare_Empty_Board (101);
      Player_Dead := False;
      Player_Death_Tick := 0;
      Lives := Settings.Initial_Lives;

      Game_Logic.Lose_Life;

      Test_Support.Assert
        (Lives = Settings.Initial_Lives - 1,
         "Lose_Life decrements Lives when Lives > 0");
      Test_Support.Assert
        (Player_Dead
           and then Player_Death_Tick = Settings.Player_Death_Ticks,
         "Lose_Life marks player dead and sets Death_Tick");

      Game_Logic.Lose_Life;

      Test_Support.Assert
        (Lives = Settings.Initial_Lives - 1
           and then Player_Death_Tick = Settings.Player_Death_Ticks,
         "Lose_Life while already dead does not decrement Lives or reset Death_Tick");

      Prepare_Empty_Board (102);
      Lives := 0;
      Player_Dead := False;
      Player_Death_Tick := 0;

      Game_Logic.Lose_Life;

      Test_Support.Assert
        (Lives = 0
           and then Player_Dead
           and then Player_Death_Tick = Settings.Player_Death_Ticks,
         "Lose_Life leaves Lives at zero and still sets Death_Tick");
   end Test_Lose_Life;

   procedure Test_Explosion_Cross_And_Bounds is
   begin
      Prepare_Empty_Board (201);
      Score := 0;

      Grid (1, 1) := Maze.Brick;
      Grid (1, 2) := Maze.Brick;
      Grid (2, 1) := Maze.Brick;
      Grid (2, 2) := Maze.Brick;
      Bombs (1) :=
        (Active => True, Row => 1, Col => 1,
         Timer => 0, Explosion_Tick => 0);

      Game_Logic.Explode_Bomb (1);

      Test_Support.Assert
        (Bombs (1).Explosion_Tick = Settings.Explosion_Duration_Ticks,
         "Explode_Bomb starts the explosion animation");
      Test_Support.Assert
        (Grid (1, 1) /= Maze.Brick
           and then Grid (1, 2) /= Maze.Brick
           and then Grid (2, 1) /= Maze.Brick,
         "Explode_Bomb destroys bricks in the in-bounds cross near a corner");
      Test_Support.Assert
        (Grid (2, 2) = Maze.Brick,
         "Explode_Bomb leaves the diagonal brick intact");
      Test_Support.Assert
        (Score = 3 * Settings.Score_Brick,
         "Explode_Bomb awards Score_Brick for each destroyed brick");

      Player_Row := 2;
      Player_Col := 1;
      Player_Dead := False;
      Player_Death_Tick := 0;
      Lives := Settings.Initial_Lives;
      Balloons (1) :=
        (Active => True, Row => 2, Col => 2,
         Dir_R => 0, Dir_C => 0, Death_Tick => 0);

      Game_Logic.Check_Explosion_Damage (1);

      Test_Support.Assert
        (Player_Dead
           and then Lives = Settings.Initial_Lives - 1
           and then Player_Death_Tick = Settings.Player_Death_Ticks,
         "Check_Explosion_Damage damages the player in the in-bounds cross");
      Test_Support.Assert
        (Balloons (1).Death_Tick = 0,
         "Check_Explosion_Damage ignores diagonal balloons near a corner");
   end Test_Explosion_Cross_And_Bounds;

   procedure Test_Explosion_Walls_Items_And_Door is
   begin
      Prepare_Empty_Board (202);
      Score := 0;

      Grid (4, 5) := Maze.Wall;
      Grid (5, 4) := Maze.Item_Score;
      Grid (5, 6) := Maze.Item_Life;
      Grid (6, 5) := Maze.Door;
      Grid (4, 4) := Maze.Item_Life;
      Bombs (1) :=
        (Active => True, Row => 5, Col => 5,
         Timer => 0, Explosion_Tick => 0);

      Game_Logic.Explode_Bomb (1);

      Test_Support.Assert
        (Grid (4, 5) = Maze.Wall,
         "Explode_Bomb does not destroy Wall cells");
      Test_Support.Assert
        (Grid (5, 4) = Maze.Empty
           and then Grid (5, 6) = Maze.Empty,
         "Explode_Bomb removes Item_Score and Item_Life from the cross");
      Test_Support.Assert
        (Grid (6, 5) = Maze.Door and then Grid (4, 4) = Maze.Item_Life,
         "Explode_Bomb leaves Door and diagonal items unchanged");
      Test_Support.Assert
        (Score = 0,
         "Explode_Bomb on walls and items awards no brick score");
   end Test_Explosion_Walls_Items_And_Door;

   procedure Test_Explosion_Brick_Item_Outcomes is
      Seen_Empty         : Boolean := False;
      Seen_Item_Life     : Boolean := False;
      Seen_Item_Score    : Boolean := False;
      Seen_Door          : Boolean := False;
      Valid_Cells        : Boolean := True;
      Always_Brick_Score : Boolean := True;
   begin
      Prepare_Empty_Board (203);
      Test_Support.Fill_Grid (Maze.Wall);
      Bombs (1) :=
        (Active => True, Row => 5, Col => 5,
         Timer => 0, Explosion_Tick => 0);

      for Seed in 1 .. 5000 loop
         Grid (5, 5) := Maze.Brick;
         Score := 0;
         Random_Utils.Reset (Gen, Seed);
         Game_Logic.Explode_Bomb (1);

         if Score /= Settings.Score_Brick then
            Always_Brick_Score := False;
         end if;

         case Grid (5, 5) is
            when Maze.Empty =>
               Seen_Empty := True;
            when Maze.Item_Life =>
               Seen_Item_Life := True;
            when Maze.Item_Score =>
               Seen_Item_Score := True;
            when Maze.Door =>
               Seen_Door := True;
            when others =>
               Valid_Cells := False;
         end case;
      end loop;

      Test_Support.Assert
        (Valid_Cells,
         "destroyed brick becomes Empty, Item_Life, Item_Score, or Door");
      Test_Support.Assert
        (Always_Brick_Score,
         "destroyed brick always awards Score_Brick");
      Test_Support.Assert
        (Seen_Empty
           and then Seen_Item_Life
           and then Seen_Item_Score
           and then Seen_Door,
         "brick destruction produces all item and Door outcomes on seeds 1..5000");
   end Test_Explosion_Brick_Item_Outcomes;

   procedure Test_Explosion_Damage_Friendly is
   begin
      Prepare_Empty_Board (204);
      Global_Balloon_Mode := Friendly;
      Score := 0;
      Lives := Settings.Initial_Lives;
      Player_Row := 2;
      Player_Col := 1;
      Player_Dead := False;
      Player_Death_Tick := 0;
      Bombs (1) :=
        (Active => True, Row => 1, Col => 1,
         Timer => 0, Explosion_Tick => 0);
      Balloons (1) :=
        (Active => True, Row => 1, Col => 2,
         Dir_R => 0, Dir_C => 0, Death_Tick => 0);
      Balloons (2) :=
        (Active => True, Row => 1, Col => 1,
         Dir_R => 0, Dir_C => 0, Death_Tick => 0);
      Balloons (3) :=
        (Active => True, Row => 2, Col => 2,
         Dir_R => 0, Dir_C => 0, Death_Tick => 0);

      Game_Logic.Check_Explosion_Damage (1);

      Test_Support.Assert
        (Player_Dead
           and then Lives = Settings.Initial_Lives - 1
           and then Player_Death_Tick = Settings.Player_Death_Ticks,
         "explosion damages the player in the cross");
      Test_Support.Assert
        (Balloons (1).Death_Tick = Settings.Balloon_Death_Ticks
           and then Balloons (2).Death_Tick = Settings.Balloon_Death_Ticks
           and then Balloons (3).Death_Tick = 0,
         "explosion sets Death_Tick only on balloons in the cross");
      Test_Support.Assert
        (Score = 2 * Settings.Score_Balloon_F,
         "Friendly balloon damage awards Score_Balloon_F per balloon");
   end Test_Explosion_Damage_Friendly;

   procedure Test_Explosion_Damage_Hostile is
   begin
      Prepare_Empty_Board (205);
      Global_Balloon_Mode := Hostile;
      Score := 0;
      Player_Row := 10;
      Player_Col := 10;
      Bombs (1) :=
        (Active => True, Row => 5, Col => 5,
         Timer => 0, Explosion_Tick => 0);
      Balloons (1) :=
        (Active => True, Row => 5, Col => 5,
         Dir_R => 0, Dir_C => 0, Death_Tick => 0);
      Balloons (2) :=
        (Active => True, Row => 5, Col => 6,
         Dir_R => 0, Dir_C => 0, Death_Tick => 0);
      Balloons (3) :=
        (Active => True, Row => 4, Col => 4,
         Dir_R => 0, Dir_C => 0, Death_Tick => 0);

      Game_Logic.Check_Explosion_Damage (1);

      Test_Support.Assert
        (Score = 2 * Settings.Score_Balloon_H,
         "Hostile balloon damage awards Score_Balloon_H per balloon");
      Test_Support.Assert
        (Balloons (1).Death_Tick = Settings.Balloon_Death_Ticks
           and then Balloons (2).Death_Tick = Settings.Balloon_Death_Ticks
           and then Balloons (3).Death_Tick = 0
           and then not Player_Dead,
         "Hostile damage affects only cross balloons, not diagonal or distant player");
   end Test_Explosion_Damage_Hostile;

   procedure Test_Move_Balloons_Hostile_Pursuit is
   begin
      Prepare_Empty_Board (301);
      Global_Balloon_Mode := Hostile;
      Player_Row := 5;
      Player_Col := 5;
      Balloons (1) :=
        (Active => True, Row => 5, Col => 8,
         Dir_R => 0, Dir_C => 0, Death_Tick => 0);
      Balloons (2) :=
        (Active => True, Row => 8, Col => 5,
         Dir_R => 0, Dir_C => 0, Death_Tick => 0);

      Game_Logic.Move_Balloons;

      Test_Support.Assert
        (Balloons (1).Row = 5 and then Balloons (1).Col = 7,
         "Hostile balloon pursues the player horizontally");
      Test_Support.Assert
        (Balloons (2).Row = 7 and then Balloons (2).Col = 5,
         "Hostile balloon pursues the player vertically");
   end Test_Move_Balloons_Hostile_Pursuit;

   procedure Test_Move_Balloons_Friendly_Random is
      All_Adjacent : Boolean := True;
   begin
      Prepare_Empty_Board (302);
      Global_Balloon_Mode := Friendly;
      Player_Row := 5;
      Player_Col := 5;

      for Seed in 1 .. 20 loop
         Random_Utils.Reset (Gen, Seed);
         Balloons (1) :=
           (Active => True, Row => 10, Col => 10,
            Dir_R => 0, Dir_C => 0, Death_Tick => 0);
         Game_Logic.Move_Balloons;

         if abs (Balloons (1).Row - 10)
           + abs (Balloons (1).Col - 10) /= 1
         then
            All_Adjacent := False;
         end if;
      end loop;

      Test_Support.Assert
        (All_Adjacent,
         "Friendly balloon makes exactly one adjacent move on seeds 1..20");
   end Test_Move_Balloons_Friendly_Random;

   procedure Test_Move_Balloons_Items is
   begin
      Prepare_Empty_Board (303);
      Global_Balloon_Mode := Hostile;
      Player_Row := 5;
      Player_Col := 10;
      Score := 500;
      Grid (5, 6) := Maze.Item_Score;
      Balloons (1) :=
        (Active => True, Row => 5, Col => 5,
         Dir_R => 0, Dir_C => 0, Death_Tick => 0);

      Game_Logic.Move_Balloons;

      Test_Support.Assert
        (Balloons (1).Row = 5 and then Balloons (1).Col = 6,
         "balloon moves onto Item_Score");
      Test_Support.Assert
        (Score = 500 - Settings.Score_Bonus_Points,
         "balloon Item_Score pickup subtracts Score_Bonus_Points");
      Test_Support.Assert
        (Grid (5, 6) = Maze.Empty,
         "balloon removes Item_Score from the grid");

      Prepare_Empty_Board (304);
      Global_Balloon_Mode := Hostile;
      Player_Row := 5;
      Player_Col := 10;
      Score := 100;
      Grid (5, 6) := Maze.Item_Score;
      Balloons (1) :=
        (Active => True, Row => 5, Col => 5,
         Dir_R => 0, Dir_C => 0, Death_Tick => 0);

      Game_Logic.Move_Balloons;

      Test_Support.Assert
        (Score = 0,
         "balloon Item_Score pickup clamps score at zero");

      Prepare_Empty_Board (305);
      Global_Balloon_Mode := Hostile;
      Player_Row := 5;
      Player_Col := 10;
      Score := 123;
      Lives := 3;
      Grid (5, 6) := Maze.Item_Life;
      Balloons (1) :=
        (Active => True, Row => 5, Col => 5,
         Dir_R => 0, Dir_C => 0, Death_Tick => 0);

      Game_Logic.Move_Balloons;

      Test_Support.Assert
        (Balloons (1).Row = 5
           and then Balloons (1).Col = 6
           and then Grid (5, 6) = Maze.Empty
           and then Score = 123
           and then Lives = 3,
         "balloon consumes Item_Life without changing score or lives");
   end Test_Move_Balloons_Items;

   procedure Test_Balloon_Player_Collision is
   begin
      Prepare_Empty_Board (306);
      Global_Balloon_Mode := Hostile;
      Player_Row := 5;
      Player_Col := 6;
      Lives := Settings.Initial_Lives;
      Player_Dead := False;
      Player_Death_Tick := 0;
      Balloons (1) :=
        (Active => True, Row => 5, Col => 5,
         Dir_R => 0, Dir_C => 0, Death_Tick => 0);

      Game_Logic.Move_Balloons;

      Test_Support.Assert
        (Balloons (1).Row = 5 and then Balloons (1).Col = 6,
         "balloon moves into the player's cell");
      Test_Support.Assert
        (Player_Dead
           and then Lives = Settings.Initial_Lives - 1
           and then Player_Death_Tick = Settings.Player_Death_Ticks,
         "balloon collision with the player calls Lose_Life");
   end Test_Balloon_Player_Collision;

   procedure Test_Handle_Player_Collision is
   begin
      Prepare_Empty_Board (401);
      Player_Row := 5;
      Player_Col := 5;
      Lives := Settings.Max_Lives_Limit - 1;
      Score := 0;
      Grid (5, 5) := Maze.Item_Life;

      Game_Logic.Handle_Player_Collision;

      Test_Support.Assert
        (Lives = Settings.Max_Lives_Limit
           and then Score = 0
           and then Grid (5, 5) = Maze.Empty,
         "Item_Life increases Lives below Max_Lives_Limit");

      Lives := Settings.Max_Lives_Limit;
      Score := 0;
      Grid (5, 5) := Maze.Item_Life;

      Game_Logic.Handle_Player_Collision;

      Test_Support.Assert
        (Lives = Settings.Max_Lives_Limit
           and then Score = Settings.Score_Extra_Life
           and then Grid (5, 5) = Maze.Empty,
         "Item_Life at Max_Lives_Limit awards Score_Extra_Life");

      Lives := Settings.Initial_Lives;
      Score := 50;
      Grid (5, 5) := Maze.Item_Score;

      Game_Logic.Handle_Player_Collision;

      Test_Support.Assert
        (Lives = Settings.Initial_Lives
           and then Score = 50 + Settings.Score_Bonus_Points
           and then Grid (5, 5) = Maze.Empty,
         "Item_Score awards Score_Bonus_Points");
   end Test_Handle_Player_Collision;

begin
   Test_Support.Start;

   Test_Reset_Game_Clears_Runtime_State;
   Test_Reset_Game_Keep_Level;
   Test_Reset_Level_Restores_Backup;
   Test_Reset_Level_New_Layout_Refreshes_Backup;
   Test_Lose_Life;
   Test_Explosion_Cross_And_Bounds;
   Test_Explosion_Walls_Items_And_Door;
   Test_Explosion_Brick_Item_Outcomes;
   Test_Explosion_Damage_Friendly;
   Test_Explosion_Damage_Hostile;
   Test_Move_Balloons_Hostile_Pursuit;
   Test_Move_Balloons_Friendly_Random;
   Test_Move_Balloons_Items;
   Test_Balloon_Player_Collision;
   Test_Handle_Player_Collision;

   Test_Support.Finish ("Game rules");
exception
   when E : others =>
      Test_Support.Report_Unexpected_Error (E);
end Test_Game_Rules;
