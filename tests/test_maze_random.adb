with Maze; use type Maze.Cell_Type;
with Game_State; use Game_State;
with Random_Utils;
with Test_Support;

procedure Test_Maze_Random is

   procedure Test_Deterministic_Seed is
      First_Grid  : Maze.Grid_Type;
      Second_Grid : Maze.Grid_Type;
      Other_Grid  : Maze.Grid_Type;
   begin
      Test_Support.Reset_With_Seed (Seed => 42, Keep_Level => False);
      First_Grid := Grid;
      Test_Support.Reset_With_Seed (Seed => 42, Keep_Level => False);
      Second_Grid := Grid;

      Test_Support.Assert (Test_Support.Same_Grid (First_Grid, Second_Grid),
              "same game seed produces the same maze");

      Test_Support.Reset_With_Seed (Seed => 43, Keep_Level => False);
      Other_Grid := Grid;

      Test_Support.Assert (not Test_Support.Same_Grid (First_Grid, Other_Grid),
              "different game seeds produce different mazes");

      Test_Support.Reset_With_Seed (Seed => 1_234_567_890, Keep_Level => False);
      First_Grid := Grid;
      Test_Support.Reset_With_Seed (Seed => 1_234_567_890, Keep_Level => False);
      Second_Grid := Grid;

      Test_Support.Assert (Test_Support.Same_Grid (First_Grid, Second_Grid),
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
         Test_Support.Reset_With_Seed (Seed => Seed, Keep_Level => False);
         Duplicate := False;

         for I in 1 .. Count loop
            if Test_Support.Same_Grid (Seen (I), Grid) then
               Duplicate := True;
               exit;
            end if;
         end loop;

         if not Duplicate then
            Count := Count + 1;
            Seen (Count) := Grid;
         end if;
      end loop;

      Test_Support.Assert (Count > 100,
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

      Test_Support.Assert (Min_Seed >= 1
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

      Test_Support.Assert (Balanced, Message);
   end Test_Uniform_Random_Below;

begin
   Test_Support.Start;

   Test_Deterministic_Seed;
   Test_More_Than_100_Mazes;
   Test_Random_Seed_Range;
   Test_Uniform_Random_Below (4, "bounded RNG is balanced for range 4");
   Test_Uniform_Random_Below (23, "bounded RNG is balanced for range 23");
   Test_Uniform_Random_Below (100, "bounded RNG is balanced for range 100");
   Test_Uniform_Random_Below (529, "bounded RNG is balanced for range 529");

   Test_Support.Finish ("Maze random");
exception
   when E : others =>
      Test_Support.Report_Unexpected_Error (E);
end Test_Maze_Random;
