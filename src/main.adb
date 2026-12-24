with Terminal_Interface.Curses; use Terminal_Interface.Curses;
with Terminal_Interface.Curses_Constants;
with Ada.Exceptions;            use Ada.Exceptions;
with Ada.Text_IO;
with Ada.Calendar;              use Ada.Calendar;

with Game_State;                use Game_State;
with Game_UI;
with Game_Logic;

procedure Main is
   Ch : Key_Code;

   procedure Update_Game_State is
      Was_Dying_No_Lives : constant Boolean :=
        Player_Dead and then (Player_Death_Tick > 0) and then (Lives = 0);
      Second_Elapsed     : constant Boolean := Clock >= Next_Tick;
   begin
      if Second_Elapsed then
         Next_Tick := Clock + 1.0;
      end if;

      Game_Logic.Tick (Second_Elapsed => Second_Elapsed);

      if Was_Dying_No_Lives then
         Flush_Input;
      end if;
   end Update_Game_State;

   function Key_To_Direction
     (Key : Key_Code; Direction : out Game_Logic.Direction) return Boolean
   is
   begin
      Direction := Game_Logic.Up;

      if Key = Key_Cursor_Up
        or else Key = Character'Pos ('w')
        or else Key = Character'Pos ('W')
      then
         Direction := Game_Logic.Up;
         return True;
      elsif Key = Key_Cursor_Down
        or else Key = Character'Pos ('s')
        or else Key = Character'Pos ('S')
      then
         Direction := Game_Logic.Down;
         return True;
      elsif Key = Key_Cursor_Left
        or else Key = Character'Pos ('a')
        or else Key = Character'Pos ('A')
      then
         Direction := Game_Logic.Left;
         return True;
      elsif Key = Key_Cursor_Right
        or else Key = Character'Pos ('d')
        or else Key = Character'Pos ('D')
      then
         Direction := Game_Logic.Right;
         return True;
      else
         return False;
      end if;
   end Key_To_Direction;

   procedure Handle_Player_Input (Key : Key_Code) is
      Direction : Game_Logic.Direction;
   begin
      if Key = Character'Pos (' ') then
         Game_Logic.Place_Bomb;
      elsif Key_To_Direction (Key, Direction) then
         Game_Logic.Move_Player (Direction);
      end if;
   end Handle_Player_Input;

   function Wait_For_Victory_Input return Boolean is
      Key : Key_Code;
   begin
      loop
         Key := Get_Keystroke (Standard_Window);
         if Key = Key_Resize then
            Game_UI.Draw_Victory;
         else
            exit when Key = Character'Pos (' ')
              or else Key = Character'Pos (ASCII.LF)
              or else Key = Character'Pos (ASCII.CR);
            if Game_UI.Is_Quit_Key (Key) then
               return True;
            end if;
         end if;
      end loop;
      return False;
   end Wait_For_Victory_Input;

begin
   begin
      Init_Screen;
      Set_Echo_Mode (False);
      Set_CBreak_Mode (True);
      Set_KeyPad_Mode (Standard_Window, True);

      declare
         Vis : Cursor_Visibility := Invisible;
      begin
         Set_Cursor_Visibility (Vis);
      exception
         when others =>
            null;
      end;
   exception
      when E : others =>
         Ada.Text_IO.Put_Line
           ("Failed to initialize screen: " & Exception_Message (E));
         return;
   end;

   Game_UI.Initialize_Colors;

   Main_Loop :
   loop
      Quit_Requested := False;

      Game_UI.Draw_Splash;
      Set_Timeout_Mode (Standard_Window, Blocking, 0);
      loop
         Ch := Get_Keystroke (Standard_Window);
         exit when Ch /= Key_Resize;
         Game_UI.Draw_Splash;
      end loop;
      if Game_UI.Is_Quit_Key (Ch) then
         exit Main_Loop;
      end if;

      Game_UI.Show_Level_Selection;
      if Quit_Requested then
         exit Main_Loop;
      end if;

      Game_Logic.Reset_Game (Keep_Level => True);
      Next_Tick := Clock + 1.0;

      Game_Loop :
      loop
         Set_Timeout_Mode (Standard_Window, Non_Blocking, 0);

         Update_Game_State;

         Game_UI.Draw_Frame;

         if Victory_Screen then
            Game_UI.Draw_Victory;
            Set_Timeout_Mode (Standard_Window, Blocking, 0);
            if Wait_For_Victory_Input then
               Quit_Requested := True;
               exit Game_Loop;
            end if;
            Game_Logic.Reset_Game;
            Next_Tick := Clock + 1.0;
            Set_Timeout_Mode (Standard_Window, Non_Blocking, 0);
         end if;

         Ch := Get_Keystroke (Standard_Window);
         if Game_UI.Is_Quit_Key (Ch) then
            exit Game_Loop;
         elsif Ch = Key_Resize then
            null;
         elsif Ch = Character'Pos ('r') or else Ch = Character'Pos ('R') then
            if Game_Logic.Handle_Restart then
               exit Game_Loop;
            end if;
         elsif Game_Logic.Is_Game_Over then
            if Ch = Character'Pos (' ') then
               exit Game_Loop;
            end if;
         elsif (not Player_Dead)
           and then (Ch /= Terminal_Interface.Curses_Constants.ERR)
         then
            Handle_Player_Input (Ch);
         end if;

         delay 0.05;
      end loop Game_Loop;

   end loop Main_Loop;

   End_Windows;
exception
   when E : others =>
      End_Windows;
      Ada.Text_IO.Put_Line
        ("Unexpected error in main loop: " & Exception_Name (E) & " - " &
         Exception_Message (E));
      raise;
end Main;
