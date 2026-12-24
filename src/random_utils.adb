package body Random_Utils is

   procedure Reset (Gen : in out Generator) is
   begin
      Raw_Random.Reset (Gen);
   end Reset;

   procedure Reset (Gen : in out Generator; Seed : Integer) is
   begin
      Raw_Random.Reset (Gen, Seed);
   end Reset;

   function Random_Below
     (Gen : in out Generator; Limit : Positive) return Natural
   is
      Accept_Count : Integer;
      Value        : Value_Range;
   begin
      if Limit > Pool_Size then
         raise Constraint_Error with "random limit exceeds pool size";
      end if;

      Accept_Count := (Pool_Size / Limit) * Limit;
      loop
         Value := Raw_Random.Random (Gen);
         exit when Integer (Value) < Accept_Count;
      end loop;
      return Natural (Integer (Value) mod Limit);
   end Random_Below;

   function Random_Seed (Gen : in out Generator) return Integer is
   begin
      return Integer (Raw_Random.Random (Gen)) + 1;
   end Random_Seed;

end Random_Utils;
