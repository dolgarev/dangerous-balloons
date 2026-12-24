with Game_Input;

package Game_Menu is

   type Menu_Outcome is
     (Continue_Selection, Confirmed, Quit_Requested);

   procedure Handle_Key
     (Key               : Game_Input.Key;
      Current_Selection : in out Integer;
      Outcome           : out Menu_Outcome);

end Game_Menu;
