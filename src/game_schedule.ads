with Ada.Calendar;

package Game_Schedule is

   type Schedule is private;

   procedure Reset
     (S   : out Schedule;
      Now : Ada.Calendar.Time);

   procedure Update
     (S              : in out Schedule;
      Now            : Ada.Calendar.Time;
      Second_Elapsed : out Boolean);

   function Next_Tick_At (S : Schedule) return Ada.Calendar.Time;

private

   type Schedule is record
      Next_Tick : Ada.Calendar.Time;
   end record;

end Game_Schedule;
