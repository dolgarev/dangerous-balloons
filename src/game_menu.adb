with Settings;

package body Game_Menu is

   procedure Handle_Key
     (Key               : Game_Input.Key;
      Current_Selection : in out Integer;
      Outcome           : out Menu_Outcome)
   is
      Action : Game_Input.Player_Action;
   begin
      Outcome := Continue_Selection;

      if Game_Input.Is_Quit_Key (Key) then
         Outcome := Quit_Requested;
         return;
      end if;

      if Game_Input.Is_Confirm_Key (Key) then
         Outcome := Confirmed;
         return;
      end if;

      Action := Game_Input.To_Player_Action (Key);
      case Action is
         when Game_Input.Move_Up | Game_Input.Move_Right =>
            if Current_Selection < Settings.Max_Levels then
               Current_Selection := Current_Selection + 1;
            else
               Current_Selection := 1;
            end if;
         when Game_Input.Move_Down | Game_Input.Move_Left =>
            if Current_Selection > 1 then
               Current_Selection := Current_Selection - 1;
            else
               Current_Selection := Settings.Max_Levels;
            end if;
         when others =>
            null;
      end case;
   end Handle_Key;

end Game_Menu;
