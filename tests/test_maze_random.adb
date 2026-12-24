with Ada.Command_Line;
with Ada.Exceptions;
with Ada.Text_IO; use Ada.Text_IO;

with Maze; use type Maze.Cell_Type;
with Game_State; use Game_State;
with Game_Logic;
with Random_Utils;

procedure Test_Maze_Random is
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

   procedure Test_Deterministic_Seed is
      First_Grid  : Maze.Grid_Type;
      Second_Grid : Maze.Grid_Type;
      Other_Grid  : Maze.Grid_Type;
   begin
      Game_Logic.Reset_Game (Seed => 42, Keep_Level => False);
      First_Grid := Grid;
      Game_Logic.Reset_Game (Seed => 42, Keep_Level => False);
      Second_Grid := Grid;

      Assert (Same_Grid (First_Grid, Second_Grid),
              "same game seed produces the same maze");

      Game_Logic.Reset_Game (Seed => 43, Keep_Level => False);
      Other_Grid := Grid;

      Assert (not Same_Grid (First_Grid, Other_Grid),
              "different game seeds produce different mazes");

      Game_Logic.Reset_Game (Seed => 1_234_567_890, Keep_Level => False);
      First_Grid := Grid;
      Game_Logic.Reset_Game (Seed => 1_234_567_890, Keep_Level => False);
      Second_Grid := Grid;

      Assert (Same_Grid (First_Grid, Second_Grid),
              "wide game seed remains deterministic");
   end Test_Deterministic_Seed;

   procedure Test_More_Than_100_Mazes is
      Seen      : array (1 .. 200) of Maze.Grid_Type :=
        [others =>
          [1 .. Maze.Max_Rows =>
            [1 .. Maze.Max_Cols => Maze.Wall]]];
      Count     : Natural := 0;
      Duplicate : Boolean;
   begin
      for Seed in 1 .. 200 loop
         Game_Logic.Reset_Game (Seed => Seed, Keep_Level => False);
         Duplicate := False;

         for I in 1 .. Count loop
            if Same_Grid (Seen (I), Grid) then
               Duplicate := True;
               exit;
            end if;
         end loop;

         if not Duplicate then
            Count := Count + 1;
            Seen (Count) := Grid;
         end if;
      end loop;

      Assert (Count > 100,
              "RNG produces more than 100 distinct maze layouts");
   end Test_More_Than_100_Mazes;

   procedure Test_Random_Seed_Range is
      Gen      : Random_Utils.Generator;
      Seed     : Integer;
      Min_Seed : Integer := Integer'Last;
      Max_Seed : Integer := Integer'First;
   begin
      Random_Utils.Reset (Gen, 777);

      for I in 1 .. 1000 loop
         Seed := Random_Utils.Random_Seed (Gen);
         if Seed < Min_Seed then
            Min_Seed := Seed;
         end if;
         if Seed > Max_Seed then
            Max_Seed := Seed;
         end if;
      end loop;

      Assert (Min_Seed >= 1
                and then Max_Seed <= Random_Utils.Pool_Size
                and then Max_Seed > 100,
              "maze seed covers a range wider than 100 values");
   end Test_Random_Seed_Range;

   procedure Test_Uniform_Random_Below
     (Limit : Positive; Message : String)
   is
      Samples_Per_Value : constant Natural := 1000;
      Counts            : array (0 .. 528) of Natural := [others => 0];
      Gen               : Random_Utils.Generator;
      Value             : Natural;
      Balanced          : Boolean := True;
   begin
      Random_Utils.Reset (Gen, 20261224);

      for I in 1 .. Limit * Samples_Per_Value loop
         Value := Random_Utils.Random_Below (Gen, Limit);
         Counts (Value) := Counts (Value) + 1;
      end loop;

      for I in 0 .. Limit - 1 loop
         if Counts (I) < 800 or else Counts (I) > 1200 then
            Balanced := False;
         end if;
      end loop;

      Assert (Balanced, Message);
   end Test_Uniform_Random_Below;

begin
   Test_Deterministic_Seed;
   Test_More_Than_100_Mazes;
   Test_Random_Seed_Range;
   Test_Uniform_Random_Below (4, "bounded RNG is balanced for range 4");
   Test_Uniform_Random_Below (23, "bounded RNG is balanced for range 23");
   Test_Uniform_Random_Below (100, "bounded RNG is balanced for range 100");
   Test_Uniform_Random_Below (529, "bounded RNG is balanced for range 529");

   if Failures = 0 then
      Put_Line ("All maze random tests passed.");
   else
      Put_Line
        ("Maze random tests failed: " & Integer'Image (Failures));
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
exception
   when E : others =>
      Put_Line
        ("Unexpected test error: " &
         Ada.Exceptions.Exception_Information (E));
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
end Test_Maze_Random;
