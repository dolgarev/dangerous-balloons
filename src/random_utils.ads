with Ada.Numerics.Discrete_Random;

package Random_Utils is
   Pool_Size : constant Integer := 2**30;
   subtype Value_Range is Integer range 0 .. Pool_Size - 1;

   package Raw_Random is new Ada.Numerics.Discrete_Random (Value_Range);
   subtype Generator is Raw_Random.Generator;

   procedure Reset (Gen : in out Generator);
   procedure Reset (Gen : in out Generator; Seed : Integer);

   function Random_Below
     (Gen : in out Generator; Limit : Positive) return Natural;
   function Random_Seed (Gen : in out Generator) return Integer;
end Random_Utils;
