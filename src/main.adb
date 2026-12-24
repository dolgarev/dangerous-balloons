with Terminal_Interface.Curses; use Terminal_Interface.Curses;
with Ada.Exceptions;            use Ada.Exceptions;
with Ada.Text_IO;
with Ada.Calendar;              use Ada.Calendar;

with Game_State;                use Game_State;
with Game_UI;
with Game_Logic;
with Game_Input;
with Game_Schedule;

procedure Main is
   Schedule : Game_Schedule.Schedule;

   procedure Update_Game_State is
      Was_Dying_No_Lives : constant Boolean :=
        Player_Dead and then (Player_Death_Tick > 0) and then (Lives = 0);
      Second_Elapsed     : Boolean;
   begin
      Game_Schedule.Update (Schedule, Clock, Second_Elapsed);
      Game_Logic.Tick (Second_Elapsed => Second_Elapsed);

      if Was_Dying_No_Lives then
         Flush_Input;
      end if;
   end Update_Game_State;

   procedure Handle_Player_Input (Key : Game_Input.Key) is
   begin
      case Game_Input.To_Player_Action (Key) is
         when Game_Input.No_Action =>
            null;
         when Game_Input.Move_Up =>
            Game_Logic.Move_Player (Game_Logic.Up);
         when Game_Input.Move_Down =>
            Game_Logic.Move_Player (Game_Logic.Down);
         when Game_Input.Move_Left =>
            Game_Logic.Move_Player (Game_Logic.Left);
         when Game_Input.Move_Right =>
            Game_Logic.Move_Player (Game_Logic.Right);
         when Game_Input.Place_Bomb =>
            Game_Logic.Place_Bomb;
      end case;
   end Handle_Player_Input;

   function Wait_For_Victory_Input return Boolean is
      Key : Game_Input.Key;
   begin
      loop
         Key := Game_UI.To_Input_Key (Get_Keystroke (Standard_Window));
         if Game_Input.Is_Resize_Key (Key) then
            Game_UI.Draw_Victory;
         elsif Game_Input.Is_Confirm_Key (Key) then
            return False;
         elsif Game_Input.Is_Quit_Key (Key) then
            return True;
         end if;
      end loop;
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
      Game_UI.Draw_Splash;
      Set_Timeout_Mode (Standard_Window, Blocking, 0);

      declare
         Key : Game_Input.Key;
      begin
         loop
            Key := Game_UI.To_Input_Key
              (Get_Keystroke (Standard_Window));
            exit when not Game_Input.Is_Resize_Key (Key);
            Game_UI.Draw_Splash;
         end loop;
         if Game_Input.Is_Quit_Key (Key) then
            exit Main_Loop;
         end if;
      end;

      declare
         Selected_Level : Integer;
         Quit           : Boolean;
      begin
         Game_UI.Show_Level_Selection (Selected_Level, Quit);
         if Quit then
            exit Main_Loop;
         end if;
         Current_Level := Selected_Level;
      end;

      Game_Logic.Reset_Game (Keep_Level => True);
      Game_Schedule.Reset (Schedule, Clock);

      Game_Loop :
      loop
         Set_Timeout_Mode (Standard_Window, Non_Blocking, 0);

         Update_Game_State;

         Game_UI.Draw_Frame;

         if Victory_Screen then
            Game_UI.Draw_Victory;
            Set_Timeout_Mode (Standard_Window, Blocking, 0);
            if Wait_For_Victory_Input then
               exit Game_Loop;
            end if;
            Game_Logic.Reset_Game;
            Game_Schedule.Reset (Schedule, Clock);
            Set_Timeout_Mode (Standard_Window, Non_Blocking, 0);
         end if;

         declare
            Key : constant Game_Input.Key :=
              Game_UI.To_Input_Key (Get_Keystroke (Standard_Window));
         begin
            if Game_Input.Is_Quit_Key (Key) then
               exit Game_Loop;
            elsif Game_Input.Is_Resize_Key (Key) then
               null;
            elsif Game_Input.Is_Restart_Key (Key) then
               if Game_Logic.Handle_Restart then
                  exit Game_Loop;
               end if;
            elsif Game_Logic.Is_Game_Over then
               if Game_Input.Is_Space_Key (Key) then
                  exit Game_Loop;
               end if;
            elsif not Player_Dead then
               Handle_Player_Input (Key);
            end if;
         end;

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
