with Ada.Calendar;
with Settings;
with Game_Input;
use type Game_Input.Player_Action;
with Game_Menu;
use type Game_Menu.Menu_Outcome;
with Game_State;
with Game_Schedule;
use type Ada.Calendar.Time;
with Test_Support;

procedure Test_Input_Logic is
   Forward_Keys : constant array (1 .. 6) of Game_Input.Key :=
     [Game_Input.Key_Up,
      Game_Input.Key_Right,
      Game_Input.Character_Key ('w'),
      Game_Input.Character_Key ('W'),
      Game_Input.Character_Key ('d'),
      Game_Input.Character_Key ('D')];
   Backward_Keys : constant array (1 .. 6) of Game_Input.Key :=
     [Game_Input.Key_Down,
      Game_Input.Key_Left,
      Game_Input.Character_Key ('s'),
      Game_Input.Character_Key ('S'),
      Game_Input.Character_Key ('a'),
      Game_Input.Character_Key ('A')];
   Confirm_Keys : constant array (1 .. 3) of Game_Input.Key :=
     [Game_Input.Character_Key (' '),
      Game_Input.Character_Key (ASCII.LF),
      Game_Input.Character_Key (ASCII.CR)];
   Ignored_Keys : constant array (1 .. 3) of Game_Input.Key :=
     [Game_Input.Key_None,
      Game_Input.Key_Resize,
      Game_Input.Character_Key ('x')];

   procedure Test_Player_Action_Mapping is
   begin
      Test_Support.Assert
        (Game_Input.To_Player_Action (Game_Input.Key_Up) =
           Game_Input.Move_Up
           and then Game_Input.To_Player_Action
             (Game_Input.Character_Key ('w')) = Game_Input.Move_Up
           and then Game_Input.To_Player_Action
             (Game_Input.Character_Key ('W')) = Game_Input.Move_Up,
         "Game_Input maps Up and W/w to Move_Up");
      Test_Support.Assert
        (Game_Input.To_Player_Action (Game_Input.Key_Down) =
           Game_Input.Move_Down
           and then Game_Input.To_Player_Action
             (Game_Input.Character_Key ('s')) = Game_Input.Move_Down
           and then Game_Input.To_Player_Action
             (Game_Input.Character_Key ('S')) = Game_Input.Move_Down,
         "Game_Input maps Down and S/s to Move_Down");
      Test_Support.Assert
        (Game_Input.To_Player_Action (Game_Input.Key_Left) =
           Game_Input.Move_Left
           and then Game_Input.To_Player_Action
             (Game_Input.Character_Key ('a')) = Game_Input.Move_Left
           and then Game_Input.To_Player_Action
             (Game_Input.Character_Key ('A')) = Game_Input.Move_Left,
         "Game_Input maps Left and A/a to Move_Left");
      Test_Support.Assert
        (Game_Input.To_Player_Action (Game_Input.Key_Right) =
           Game_Input.Move_Right
           and then Game_Input.To_Player_Action
             (Game_Input.Character_Key ('d')) = Game_Input.Move_Right
           and then Game_Input.To_Player_Action
             (Game_Input.Character_Key ('D')) = Game_Input.Move_Right,
         "Game_Input maps Right and D/d to Move_Right");
      Test_Support.Assert
        (Game_Input.To_Player_Action (Game_Input.Character_Key (' ')) =
           Game_Input.Place_Bomb,
         "Game_Input maps space to Place_Bomb");
      Test_Support.Assert
        (Game_Input.To_Player_Action (Game_Input.Key_None) =
           Game_Input.No_Action
           and then Game_Input.To_Player_Action (Game_Input.Key_Resize) =
             Game_Input.No_Action
           and then Game_Input.To_Player_Action
             (Game_Input.Character_Key ('x')) = Game_Input.No_Action,
         "Game_Input ignores unknown, resize, and no-key inputs");
   end Test_Player_Action_Mapping;

   procedure Test_Key_Predicates is
   begin
      Test_Support.Assert
        (Game_Input.Is_Quit_Key (Game_Input.Character_Key ('q'))
           and then Game_Input.Is_Quit_Key
             (Game_Input.Character_Key ('Q'))
           and then not Game_Input.Is_Quit_Key
             (Game_Input.Character_Key ('x')),
         "Game_Input recognizes q/Q as quit keys");
      Test_Support.Assert
        (Game_Input.Is_Restart_Key (Game_Input.Character_Key ('r'))
           and then Game_Input.Is_Restart_Key
             (Game_Input.Character_Key ('R'))
           and then not Game_Input.Is_Restart_Key
             (Game_Input.Character_Key ('x')),
         "Game_Input recognizes r/R as restart keys");
      Test_Support.Assert
        (Game_Input.Is_Confirm_Key (Game_Input.Character_Key (' '))
           and then Game_Input.Is_Confirm_Key
             (Game_Input.Character_Key (ASCII.LF))
           and then Game_Input.Is_Confirm_Key
             (Game_Input.Character_Key (ASCII.CR))
           and then not Game_Input.Is_Confirm_Key
             (Game_Input.Character_Key ('x')),
         "Game_Input recognizes space/Enter as confirm keys");
      Test_Support.Assert
        (Game_Input.Is_Space_Key (Game_Input.Character_Key (' '))
           and then not Game_Input.Is_Space_Key
             (Game_Input.Character_Key (ASCII.LF)),
         "Game_Input distinguishes space from Enter");
      Test_Support.Assert
        (Game_Input.Is_Resize_Key (Game_Input.Key_Resize)
           and then not Game_Input.Is_Resize_Key (Game_Input.Key_None)
           and then not Game_Input.Is_Resize_Key (Game_Input.Key_Up),
         "Game_Input recognizes resize keys");
   end Test_Key_Predicates;

   procedure Test_Menu_Selection is
      Selection : Integer;
      Outcome   : Game_Menu.Menu_Outcome;
      Forward_Ok  : Boolean := True;
      Backward_Ok : Boolean := True;
   begin
      for K of Forward_Keys loop
         Selection := 1;
         Game_Menu.Handle_Key (K, Selection, Outcome);
         if Selection /= 2 or else Outcome /= Game_Menu.Continue_Selection then
            Forward_Ok := False;
         end if;
      end loop;
      Test_Support.Assert
        (Forward_Ok, "Game_Menu forward keys increment the selection");

      for K of Backward_Keys loop
         Selection := 2;
         Game_Menu.Handle_Key (K, Selection, Outcome);
         if Selection /= 1 or else Outcome /= Game_Menu.Continue_Selection then
            Backward_Ok := False;
         end if;
      end loop;
      Test_Support.Assert
        (Backward_Ok, "Game_Menu backward keys decrement the selection");

      Selection := Settings.Max_Levels;
      Game_Menu.Handle_Key (Game_Input.Key_Up, Selection, Outcome);
      Test_Support.Assert
        (Selection = 1 and then Outcome = Game_Menu.Continue_Selection,
         "Game_Menu forward selection wraps from last level to first");

      Selection := 1;
      Game_Menu.Handle_Key (Game_Input.Key_Down, Selection, Outcome);
      Test_Support.Assert
        (Selection = Settings.Max_Levels
           and then Outcome = Game_Menu.Continue_Selection,
         "Game_Menu backward selection wraps from first level to last");
   end Test_Menu_Selection;

   procedure Test_Menu_Outcomes is
      Selection : Integer := 4;
      Outcome   : Game_Menu.Menu_Outcome;
      Confirm_Ok : Boolean := True;
   begin
      Game_State.Current_Level := 5;

      for K of Confirm_Keys loop
         Selection := 4;
         Game_Menu.Handle_Key (K, Selection, Outcome);
         if Selection /= 4 or else Outcome /= Game_Menu.Confirmed then
            Confirm_Ok := False;
         end if;
      end loop;
      Test_Support.Assert
        (Confirm_Ok, "Game_Menu confirm keys return Confirmed without changing selection");
      Test_Support.Assert
        (Game_State.Current_Level = 5,
         "Game_Menu leaves Current_Level unchanged for the caller");

      Selection := 3;
      Game_Menu.Handle_Key
        (Game_Input.Character_Key ('q'), Selection, Outcome);
      Test_Support.Assert
        (Selection = 3 and then Outcome = Game_Menu.Quit_Requested,
         "Game_Menu q/Q requests quit without changing selection");

      Selection := 3;
      Game_Menu.Handle_Key
        (Game_Input.Character_Key ('Q'), Selection, Outcome);
      Test_Support.Assert
        (Selection = 3 and then Outcome = Game_Menu.Quit_Requested,
         "Game_Menu uppercase Q also requests quit");

      declare
         Ignored_Ok : Boolean := True;
      begin
         for K of Ignored_Keys loop
            Selection := 3;
            Game_Menu.Handle_Key (K, Selection, Outcome);
            if Selection /= 3
              or else Outcome /= Game_Menu.Continue_Selection
            then
               Ignored_Ok := False;
            end if;
         end loop;
         Test_Support.Assert
           (Ignored_Ok, "Game_Menu ignores resize, no-key, and unknown keys");
      end;
   end Test_Menu_Outcomes;

   procedure Test_Schedule is
      T0      : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      S       : Game_Schedule.Schedule;
      Elapsed : Boolean;
   begin
      Game_Schedule.Reset (S, T0);
      Test_Support.Assert
        (Game_Schedule.Next_Tick_At (S) = T0 + 1.0,
         "Game_Schedule.Reset schedules the next tick one second later");

      Game_Schedule.Update (S, T0 + 0.5, Elapsed);
      Test_Support.Assert
        (not Elapsed and then Game_Schedule.Next_Tick_At (S) = T0 + 1.0,
         "Game_Schedule.Update does not fire before the deadline");

      Game_Schedule.Update (S, T0 + 1.0, Elapsed);
      Test_Support.Assert
        (Elapsed and then Game_Schedule.Next_Tick_At (S) = T0 + 2.0,
         "Game_Schedule.Update fires at the deadline and reschedules");

      Game_Schedule.Update (S, T0 + 1.5, Elapsed);
      Test_Support.Assert
        (not Elapsed and then Game_Schedule.Next_Tick_At (S) = T0 + 2.0,
         "Game_Schedule.Update waits for the next scheduled second");

      Game_Schedule.Update (S, T0 + 2.2, Elapsed);
      Test_Support.Assert
        (Elapsed and then Game_Schedule.Next_Tick_At (S) = T0 + 3.2,
         "Game_Schedule.Update reschedules relative to the current time");
   end Test_Schedule;

begin
   Test_Support.Start;

   Test_Player_Action_Mapping;
   Test_Key_Predicates;
   Test_Menu_Selection;
   Test_Menu_Outcomes;
   Test_Schedule;

   Test_Support.Finish ("Input logic");
exception
   when E : others =>
      Test_Support.Report_Unexpected_Error (E);
end Test_Input_Logic;
