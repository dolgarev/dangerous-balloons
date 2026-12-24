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

   if Has_Colors then
      begin
         Game_UI.Initialize_Colors;
      exception
         when others =>
            null;
      end;
   end if;

   Main_Loop :
   loop
      Quit_Requested := False;

      Game_UI.Draw_Splash;
      Set_Timeout_Mode (Standard_Window, Blocking, 0);
      Ch := Get_Keystroke (Standard_Window);
      if Ch = Character'Pos ('q') or else Ch = Character'Pos ('Q') then
         exit Main_Loop;
      end if;

      Game_UI.Show_Level_Selection;
      if Quit_Requested then
         exit Main_Loop;
      end if;

      Game_Logic.Reset_Game (Keep_Level => True);

      Game_Loop :
      loop
         Set_Timeout_Mode (Standard_Window, Non_Blocking, 0);

         Update_Game_State;

         Game_UI.Draw_Frame;

         if Victory_Screen then
            Game_UI.Draw_Victory;
            Set_Timeout_Mode (Standard_Window, Blocking, 0);
            loop
               Ch := Get_Keystroke (Standard_Window);
               exit when Ch = Character'Pos (' ')
                 or else Ch = Character'Pos (ASCII.LF)
                 or else Ch = Character'Pos (ASCII.CR);
               if Ch = Character'Pos ('q') or else Ch = Character'Pos ('Q')
               then
                  Quit_Requested := True;
                  exit Game_Loop;
               end if;
            end loop;
            Game_Logic.Reset_Game;
            Set_Timeout_Mode (Standard_Window, Non_Blocking, 0);
         end if;

         Ch := Get_Keystroke (Standard_Window);
         if Ch = Character'Pos ('q') or else Ch = Character'Pos ('Q') then
            exit Game_Loop;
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
            if Ch = Character'Pos (' ') then
               Game_Logic.Place_Bomb;
            elsif Ch = Key_Cursor_Up or else Ch = Character'Pos ('w')
              or else Ch = Character'Pos ('W')
            then
               Game_Logic.Move_Player (Game_Logic.Up);
            elsif Ch = Key_Cursor_Down or else Ch = Character'Pos ('s')
              or else Ch = Character'Pos ('S')
            then
               Game_Logic.Move_Player (Game_Logic.Down);
            elsif Ch = Key_Cursor_Left or else Ch = Character'Pos ('a')
              or else Ch = Character'Pos ('A')
            then
               Game_Logic.Move_Player (Game_Logic.Left);
            elsif Ch = Key_Cursor_Right or else Ch = Character'Pos ('d')
              or else Ch = Character'Pos ('D')
            then
               Game_Logic.Move_Player (Game_Logic.Right);
            end if;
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
