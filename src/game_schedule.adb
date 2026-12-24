package body Game_Schedule is
   use type Ada.Calendar.Time;

   procedure Reset
     (S   : out Schedule;
      Now : Ada.Calendar.Time)
   is
   begin
      S.Next_Tick := Now + 1.0;
   end Reset;

   procedure Update
     (S              : in out Schedule;
      Now            : Ada.Calendar.Time;
      Second_Elapsed : out Boolean)
   is
   begin
      Second_Elapsed := Now >= S.Next_Tick;
      if Second_Elapsed then
         S.Next_Tick := Now + 1.0;
      end if;
   end Update;

   function Next_Tick_At (S : Schedule) return Ada.Calendar.Time is
   begin
      return S.Next_Tick;
   end Next_Tick_At;

end Game_Schedule;
