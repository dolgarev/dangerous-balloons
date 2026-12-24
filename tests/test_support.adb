with Ada.Command_Line;
with Ada.Text_IO; use Ada.Text_IO;

with Game_Logic;
with Game_State; use Game_State;

package body Test_Support is
   use type Maze.Cell_Type;

   Failures : Natural := 0;

   procedure Start is
   begin
      Failures := 0;
   end Start;

   procedure Assert (Condition : Boolean; Message : String) is
   begin
      if Condition then
         Put_Line ("PASS: " & Message);
      else
         Failures := Failures + 1;
         Put_Line ("FAIL: " & Message);
      end if;
   end Assert;

   procedure Finish (Suite : String) is
   begin
      if Failures = 0 then
         Put_Line ("All " & Suite & " tests passed.");
      else
         Put_Line
           (Suite & " tests failed: " & Natural'Image (Failures));
         Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
      end if;
   end Finish;

   procedure Report_Unexpected_Error
     (E : Ada.Exceptions.Exception_Occurrence)
   is
   begin
      Put_Line
        ("Unexpected test error: " &
         Ada.Exceptions.Exception_Information (E));
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end Report_Unexpected_Error;

   procedure Clear_Entities is
   begin
      for I in Bombs'Range loop
         Bombs (I) :=
           (Active => False, Row => 0, Col => 0,
            Timer => 0, Explosion_Tick => 0);
      end loop;
      for I in Balloons'Range loop
         Balloons (I) :=
           (Active => False, Row => 0, Col => 0,
            Dir_R => 0, Dir_C => 0, Death_Tick => 0);
      end loop;
   end Clear_Entities;

   procedure Reset_With_Seed
     (Seed : Integer; Keep_Level : Boolean := False)
   is
   begin
      Game_Logic.Reset_Game (Seed => Seed, Keep_Level => Keep_Level);
   end Reset_With_Seed;

   procedure Fill_Grid (Cell : Maze.Cell_Type) is
   begin
      for R in 1 .. Maze.Max_Rows loop
         for C in 1 .. Maze.Max_Cols loop
            Grid (R, C) := Cell;
         end loop;
      end loop;
   end Fill_Grid;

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

   function Same_Grid (Left, Right : Maze.Grid_Type) return Boolean is
   begin
      for R in 1 .. Maze.Max_Rows loop
         for C in 1 .. Maze.Max_Cols loop
            if Left (R, C) /= Right (R, C) then
               return False;
            end if;
         end loop;
      end loop;
      return True;
   end Same_Grid;
end Test_Support;
