with Maze; use type Maze.Cell_Type;
with Settings;
with Game_State; use Game_State;
with Game_Logic;
with Test_Support;

procedure Test_Balloon_Spawn is

   function Has_Duplicate_Positions return Boolean is
   begin
      for I in Balloons'Range loop
         if Balloons (I).Active then
            for J in I + 1 .. Balloons'Last loop
               if Balloons (J).Active
                 and then Balloons (J).Row = Balloons (I).Row
                 and then Balloons (J).Col = Balloons (I).Col
               then
                  return True;
               end if;
            end loop;
         end if;
      end loop;
      return False;
   end Has_Duplicate_Positions;

   function All_Positions_Are_Eligible return Boolean is
   begin
      for I in Balloons'Range loop
         if Balloons (I).Active then
            declare
               R : constant Integer := Balloons (I).Row;
               C : constant Integer := Balloons (I).Col;
            begin
               if not Maze.In_Bounds (R, C)
                 or else Grid (R, C) /= Maze.Empty
                 or else not ((R > 4) or (C > 4))
               then
                  return False;
               end if;
            end;
         end if;
      end loop;
      return True;
   end All_Positions_Are_Eligible;

   procedure Test_Planned_Spawn_Is_Unique is
      All_Valid : Boolean := True;
   begin
      for Seed in 1 .. 10 loop
         Test_Support.Reset_With_Seed (Seed => Seed, Keep_Level => False);
         for Level in Settings.Initial_Level .. Settings.Max_Levels loop
            Current_Level := Level;
            Game_Logic.Reset_Level (New_Layout => True);
            declare
               Expected : Integer :=
                 (Settings.Initial_Balloons - 1) + Level;
            begin
               if Expected > Settings.Max_Balloons then
                  Expected := Settings.Max_Balloons;
               end if;
               if Test_Support.Active_Balloon_Count /= Expected
                 or else Has_Duplicate_Positions
                 or else not All_Positions_Are_Eligible
               then
                  All_Valid := False;
               end if;
            end;
         end loop;
      end loop;

      Test_Support.Assert (All_Valid,
              "every level spawns planned unique balloons on eligible cells");
   end Test_Planned_Spawn_Is_Unique;

   procedure Test_Limited_Eligible_Cells is
   begin
      Test_Support.Reset_With_Seed (Seed => 777, Keep_Level => False);
      Test_Support.Fill_Grid (Maze.Wall);
      Grid (5, 5) := Maze.Empty;
      Grid (6, 6) := Maze.Empty;
      Current_Level := Settings.Initial_Level;

      Game_Logic.Spawn_Balloons;

      Test_Support.Assert (Test_Support.Active_Balloon_Count = 2,
              "spawn is limited by the number of eligible cells");
      Test_Support.Assert (not Has_Duplicate_Positions,
              "limited spawn still produces unique positions");
      Test_Support.Assert (All_Positions_Are_Eligible,
              "limited spawn uses only eligible cells");
   end Test_Limited_Eligible_Cells;

   procedure Test_No_Eligible_Cells is
   begin
      Test_Support.Reset_With_Seed (Seed => 888, Keep_Level => False);
      Test_Support.Fill_Grid (Maze.Wall);
      Current_Level := Settings.Initial_Level;

      Game_Logic.Spawn_Balloons;

      Test_Support.Assert (Test_Support.Active_Balloon_Count = 0,
              "no eligible cells produces no balloons");
   end Test_No_Eligible_Cells;

   procedure Test_Spawn_Respects_Balloon_Array_Size is
   begin
      Test_Support.Reset_With_Seed (Seed => 999, Keep_Level => False);
      Current_Level := 100;

      Game_Logic.Reset_Level (New_Layout => True);

      Test_Support.Assert (Test_Support.Active_Balloon_Count = Settings.Max_Balloons,
              "spawn count is capped by the balloon array size");
      Test_Support.Assert (not Has_Duplicate_Positions,
              "capped spawn still produces unique positions");
   end Test_Spawn_Respects_Balloon_Array_Size;

begin
   Test_Support.Start;

   Test_Planned_Spawn_Is_Unique;
   Test_Limited_Eligible_Cells;
   Test_No_Eligible_Cells;
   Test_Spawn_Respects_Balloon_Array_Size;

   Test_Support.Finish ("Balloon spawn");
exception
   when E : others =>
      Test_Support.Report_Unexpected_Error (E);
end Test_Balloon_Spawn;
