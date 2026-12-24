with Terminal_Interface.Curses;

package Game_UI is

   function Is_Quit_Key (Key : Terminal_Interface.Curses.Key_Code) return Boolean;

   procedure Initialize_Colors;
   procedure Draw_Splash;
   procedure Show_Level_Selection;
   procedure Draw_Frame;
   procedure Draw_Victory;

end Game_UI;
