with Ada.Exceptions;
with Maze;

package Test_Support is
   procedure Start;
   procedure Assert (Condition : Boolean; Message : String);
   procedure Finish (Suite : String);
   procedure Report_Unexpected_Error
     (E : Ada.Exceptions.Exception_Occurrence);

   procedure Clear_Entities;
   procedure Reset_With_Seed
     (Seed : Integer; Keep_Level : Boolean := False);
   procedure Fill_Grid (Cell : Maze.Cell_Type);
   function Active_Balloon_Count return Natural;
   function Same_Grid (Left, Right : Maze.Grid_Type) return Boolean;
end Test_Support;
