with Maze; use type Maze.Cell_Type;
with Test_Support;

procedure Test_Maze_Rules is
   type Position is record
      Row : Integer;
      Col : Integer;
   end record;
   type Position_Array is
     array (1 .. Maze.Max_Rows * Maze.Max_Cols) of Position;
   Directions : constant array (1 .. 4) of Maze.Grid_Offset :=
     [(DR => -1, DC => 0),
      (DR => 1, DC => 0),
      (DR => 0, DC => -1),
      (DR => 0, DC => 1)];

   function With_Seed (Message : String; Seed : Integer) return String is
   begin
      if Seed = 0 then
         return Message;
      else
         return Message & " (first failing seed" &
           Integer'Image (Seed) & ")";
      end if;
   end With_Seed;

   function All_Empty_Reachable (G : Maze.Grid_Type) return Boolean is
      Visited     : array (1 .. Maze.Max_Rows, 1 .. Maze.Max_Cols) of
        Boolean :=
          [1 .. Maze.Max_Rows =>
            [1 .. Maze.Max_Cols => False]];
      Queue       : Position_Array;
      Head        : Natural := 1;
      Tail        : Natural := 1;
      Total_Empty : Natural := 0;
      Reached     : Natural := 0;
      P           : Position;
      NR, NC      : Integer;
   begin
      if G (2, 2) /= Maze.Empty then
         return False;
      end if;

      for R in 1 .. Maze.Max_Rows loop
         for C in 1 .. Maze.Max_Cols loop
            if G (R, C) = Maze.Empty then
               Total_Empty := Total_Empty + 1;
            end if;
         end loop;
      end loop;

      Queue (1) := (Row => 2, Col => 2);
      Visited (2, 2) := True;
      Reached := 1;

      while Head <= Tail loop
         P := Queue (Head);
         Head := Head + 1;

         for Dir of Directions loop
            NR := P.Row + Dir.DR;
            NC := P.Col + Dir.DC;
            if Maze.In_Bounds (NR, NC)
              and then not Visited (NR, NC)
              and then G (NR, NC) = Maze.Empty
            then
               Visited (NR, NC) := True;
               Reached := Reached + 1;
               Tail := Tail + 1;
               Queue (Tail) := (Row => NR, Col => NC);
            end if;
         end loop;
      end loop;

      return Reached = Total_Empty;
   end All_Empty_Reachable;

   procedure Test_Maze_Generation_Invariants is
      G               : Maze.Grid_Type;
      Borders_Ok      : Boolean := True;
      Start_Ok        : Boolean := True;
      Odd_Nodes_Ok    : Boolean := True;
      Terrain_Ok      : Boolean := True;
      Reachable_Ok    : Boolean := True;
      Borders_Seed    : Integer := 0;
      Start_Seed      : Integer := 0;
      Odd_Nodes_Seed  : Integer := 0;
      Terrain_Seed    : Integer := 0;
      Reachable_Seed  : Integer := 0;
   begin
      for Seed in 1 .. 50 loop
         Maze.Generate (G, Seed);

         if Borders_Ok then
            for R in 1 .. Maze.Max_Rows loop
               if G (R, 1) /= Maze.Wall
                 or else G (R, Maze.Max_Cols) /= Maze.Wall
               then
                  Borders_Ok := False;
                  Borders_Seed := Seed;
                  exit;
               end if;
            end loop;
            if Borders_Ok then
               for C in 1 .. Maze.Max_Cols loop
                  if G (1, C) /= Maze.Wall
                    or else G (Maze.Max_Rows, C) /= Maze.Wall
                  then
                     Borders_Ok := False;
                     Borders_Seed := Seed;
                     exit;
                  end if;
               end loop;
            end if;
         end if;

         if Start_Ok
           and then (G (2, 2) /= Maze.Empty
                       or else G (2, 3) /= Maze.Empty
                       or else G (3, 2) /= Maze.Empty)
         then
            Start_Ok := False;
            Start_Seed := Seed;
         end if;

         if Odd_Nodes_Ok then
            for R in 1 .. Maze.Max_Rows loop
               for C in 1 .. Maze.Max_Cols loop
                  if R mod 2 = 1
                    and then C mod 2 = 1
                    and then G (R, C) /= Maze.Wall
                  then
                     Odd_Nodes_Ok := False;
                     Odd_Nodes_Seed := Seed;
                     exit;
                  end if;
               end loop;
               exit when not Odd_Nodes_Ok;
            end loop;
         end if;

         if Terrain_Ok then
            for R in 1 .. Maze.Max_Rows loop
               for C in 1 .. Maze.Max_Cols loop
                  if G (R, C) = Maze.Item_Life
                    or else G (R, C) = Maze.Item_Score
                    or else G (R, C) = Maze.Door
                  then
                     Terrain_Ok := False;
                     Terrain_Seed := Seed;
                     exit;
                  end if;
               end loop;
               exit when not Terrain_Ok;
            end loop;
         end if;

         if Reachable_Ok and then not All_Empty_Reachable (G) then
            Reachable_Ok := False;
            Reachable_Seed := Seed;
         end if;
      end loop;

      Test_Support.Assert
        (Borders_Ok,
         With_Seed ("Maze.Generate keeps borders Wall on seeds 1..50",
                    Borders_Seed));
      Test_Support.Assert
        (Start_Ok,
         With_Seed ("Maze.Generate leaves the start zone Empty on seeds 1..50",
                    Start_Seed));
      Test_Support.Assert
        (Odd_Nodes_Ok,
         With_Seed
           ("Maze.Generate keeps odd/odd nodes Wall on seeds 1..50",
            Odd_Nodes_Seed));
      Test_Support.Assert
        (Terrain_Ok,
         With_Seed
           ("Maze.Generate creates only Empty, Wall, or Brick cells on seeds 1..50",
            Terrain_Seed));
      Test_Support.Assert
        (Reachable_Ok,
         With_Seed
           ("every Empty Maze.Generate cell is reachable from (2,2) on seeds 1..50",
            Reachable_Seed));
   end Test_Maze_Generation_Invariants;

begin
   Test_Support.Start;

   Test_Maze_Generation_Invariants;

   Test_Support.Finish ("Maze rules");
exception
   when E : others =>
      Test_Support.Report_Unexpected_Error (E);
end Test_Maze_Rules;
