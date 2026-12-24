with Ada.Command_Line;
with Ada.Exceptions;
with Ada.Text_IO; use Ada.Text_IO;

with Maze; use type Maze.Cell_Type;
with Settings;
with Game_State; use Game_State;
with Game_Logic;

procedure Test_Balloon_Spawn is
   Failures : Natural := 0;

   procedure Assert (Condition : Boolean; Message : String) is
   begin
      if Condition then
         Put_Line ("PASS: " & Message);
      else
         Failures := Failures + 1;
         Put_Line ("FAIL: " & Message);
      end if;
   end Assert;

   function Active_Balloon_Count return Natural is
      Count : Natural := 0;
   begin
      for I in Balloons'Range loop
         if Balloons (I).Active then
            Count := Count + 1;
         end if;
      end loop;
      return Count;
   end Active_Balloon_Count;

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
         Game_Logic.Reset_Game (Seed => Seed, Keep_Level => False);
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
               if Active_Balloon_Count /= Expected
                 or else Has_Duplicate_Positions
                 or else not All_Positions_Are_Eligible
               then
                  All_Valid := False;
               end if;
            end;
         end loop;
      end loop;

      Assert (All_Valid,
              "every level spawns planned unique balloons on eligible cells");
   end Test_Planned_Spawn_Is_Unique;

   procedure Test_Limited_Eligible_Cells is
   begin
      Game_Logic.Reset_Game (Seed => 777, Keep_Level => False);
      for R in 1 .. Maze.Max_Rows loop
         for C in 1 .. Maze.Max_Cols loop
            Grid (R, C) := Maze.Wall;
         end loop;
      end loop;
      Grid (5, 5) := Maze.Empty;
      Grid (6, 6) := Maze.Empty;
      Current_Level := Settings.Initial_Level;

      Game_Logic.Spawn_Balloons;

      Assert (Active_Balloon_Count = 2,
              "spawn is limited by the number of eligible cells");
      Assert (not Has_Duplicate_Positions,
              "limited spawn still produces unique positions");
      Assert (All_Positions_Are_Eligible,
              "limited spawn uses only eligible cells");
   end Test_Limited_Eligible_Cells;

   procedure Test_No_Eligible_Cells is
   begin
      Game_Logic.Reset_Game (Seed => 888, Keep_Level => False);
      for R in 1 .. Maze.Max_Rows loop
         for C in 1 .. Maze.Max_Cols loop
            Grid (R, C) := Maze.Wall;
         end loop;
      end loop;
      Current_Level := Settings.Initial_Level;

      Game_Logic.Spawn_Balloons;

      Assert (Active_Balloon_Count = 0,
              "no eligible cells produces no balloons");
   end Test_No_Eligible_Cells;

   procedure Test_Spawn_Respects_Balloon_Array_Size is
   begin
      Game_Logic.Reset_Game (Seed => 999, Keep_Level => False);
      Current_Level := 100;

      Game_Logic.Reset_Level (New_Layout => True);

      Assert (Active_Balloon_Count = Settings.Max_Balloons,
              "spawn count is capped by the balloon array size");
      Assert (not Has_Duplicate_Positions,
              "capped spawn still produces unique positions");
   end Test_Spawn_Respects_Balloon_Array_Size;

begin
   Test_Planned_Spawn_Is_Unique;
   Test_Limited_Eligible_Cells;
   Test_No_Eligible_Cells;
   Test_Spawn_Respects_Balloon_Array_Size;

   if Failures = 0 then
      Put_Line ("All balloon spawn tests passed.");
   else
      Put_Line
        ("Balloon spawn tests failed: " & Integer'Image (Failures));
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
exception
   when E : others =>
      Put_Line
        ("Unexpected test error: " &
         Ada.Exceptions.Exception_Information (E));
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
end Test_Balloon_Spawn;
