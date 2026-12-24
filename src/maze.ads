with Settings;

package Maze is

   type Cell_Type is (Empty, Wall, Brick, Item_Life, Item_Score, Door);
   
   Max_Rows : constant Positive := Settings.Max_Rows;
   Max_Cols : constant Positive := Settings.Max_Cols;
   
   type Grid_Type is array (1 .. Max_Rows, 1 .. Max_Cols) of Cell_Type;

   type Grid_Offset is record
      DR : Integer;
      DC : Integer;
   end record;

   Explosion_Offsets : constant array (1 .. 5) of Grid_Offset :=
     [(DR => -1, DC => 0),
      (DR => 0, DC => -1),
      (DR => 0, DC => 0),
      (DR => 0, DC => 1),
      (DR => 1, DC => 0)];

   function In_Bounds (R, C : Integer) return Boolean;

   procedure Generate (Grid : out Grid_Type);
   procedure Generate (Grid : out Grid_Type; Seed : Integer);

end Maze;
