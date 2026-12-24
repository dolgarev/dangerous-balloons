with Terminal_Interface.Curses;
with Game_Input;

package Game_UI is

   function To_Input_Key
     (Key : Terminal_Interface.Curses.Key_Code) return Game_Input.Key;

   procedure Initialize_Colors;
   procedure Draw_Splash;
   procedure Show_Level_Selection
     (Selected_Level : out Integer;
      Quit           : out Boolean);
   procedure Draw_Frame;
   procedure Draw_Victory;

end Game_UI;
