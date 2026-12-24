with Ada.Calendar; use type Ada.Calendar.Time;

with Maze;
with Settings;
with Game_State; use Game_State;
with Game_Logic;
with Game_Schedule;
with Test_Support;

procedure Test_Level_Transition is

   procedure Test_Tick_Transition_After_Phases is
      Expected_Level : constant Integer := Settings.Initial_Level + 1;
      Scheduled_Tick : constant Ada.Calendar.Time :=
        Ada.Calendar.Clock + 5.0;
      Schedule       : Game_Schedule.Schedule;
   begin
      Test_Support.Reset_With_Seed (Seed => 101, Keep_Level => False);
      Test_Support.Clear_Entities;
      Game_Schedule.Reset (Schedule, Scheduled_Tick - 1.0);
      Balloons (1).Active     := True;
      Balloons (1).Row        := 5;
      Balloons (1).Col        := 5;
      Balloons (1).Death_Tick := 1;

      Game_Logic.Tick;

      Test_Support.Assert (Current_Level = Expected_Level,
              "Tick advances to the next level");
      Test_Support.Assert (not Player_Dead
                and then Player_Row = 2
                and then Player_Col = 2,
              "new level starts with a live player at the start cell");
      Test_Support.Assert (Balloon_Tick = 0,
              "remaining Tick phases do not run after the level transition");
      Test_Support.Assert (Test_Support.Active_Balloon_Count > 0,
              "new level spawns balloons");
      Test_Support.Assert (Game_Schedule.Next_Tick_At (Schedule) = Scheduled_Tick,
              "level transition preserves the main loop tick schedule");
   end Test_Tick_Transition_After_Phases;

   procedure Test_Reset_Level_Preserves_Next_Tick is
      Scheduled_Tick : constant Ada.Calendar.Time :=
        Ada.Calendar.Clock + 5.0;
      Schedule       : Game_Schedule.Schedule;
   begin
      Test_Support.Reset_With_Seed (Seed => 606, Keep_Level => False);
      Game_Schedule.Reset (Schedule, Scheduled_Tick - 1.0);

      Game_Logic.Reset_Level;

      Test_Support.Assert (Game_Schedule.Next_Tick_At (Schedule) = Scheduled_Tick,
              "Reset_Level preserves the main loop tick schedule");
   end Test_Reset_Level_Preserves_Next_Tick;

   procedure Test_Player_Death_Retry_After_Phases is
   begin
      Test_Support.Reset_With_Seed (Seed => 202, Keep_Level => False);
      Test_Support.Clear_Entities;
      Player_Dead       := True;
      Player_Death_Tick := 1;
      Player_Row        := 7;
      Player_Col        := 7;
      Lives             := 2;
      Balloon_Tick      := 0;

      Game_Logic.Tick;

      Test_Support.Assert (not Player_Dead
                and then Player_Row = 2
                and then Player_Col = 2,
              "death animation restart restores the player position");
      Test_Support.Assert (Lives = 2,
              "death animation restart keeps remaining lives");
      Test_Support.Assert (Balloon_Tick = 0,
              "remaining Tick phases do not run after the retry reset");
   end Test_Player_Death_Retry_After_Phases;

   procedure Test_Door_Transition_After_Move is
      Expected_Level : constant Integer := Settings.Initial_Level + 1;
   begin
      Test_Support.Reset_With_Seed (Seed => 303, Keep_Level => False);
      Test_Support.Clear_Entities;
      Player_Row  := 2;
      Player_Col  := 2;
      Lives       := Settings.Initial_Lives;
      Grid (2, 3) := Maze.Door;

      Game_Logic.Move_Player (Game_Logic.Right);

      Test_Support.Assert (Current_Level = Expected_Level,
              "entering the door advances to the next level");
      Test_Support.Assert (not Player_Dead
                and then Player_Row = 2
                and then Player_Col = 2,
              "door transition resets the player");
      Test_Support.Assert (Test_Support.Active_Balloon_Count > 0,
              "door transition spawns balloons on the new level");
   end Test_Door_Transition_After_Move;

   procedure Test_Door_Transition_After_Collision_Check is
      Expected_Level : constant Integer := Settings.Initial_Level + 1;
   begin
      Test_Support.Reset_With_Seed (Seed => 404, Keep_Level => False);
      Test_Support.Clear_Entities;
      Player_Row  := 2;
      Player_Col  := 2;
      Lives       := Settings.Initial_Lives;
      Grid (2, 3) := Maze.Door;
      Balloons (1).Active     := True;
      Balloons (1).Row        := 2;
      Balloons (1).Col        := 3;
      Balloons (1).Death_Tick := 0;

      Game_Logic.Move_Player (Game_Logic.Right);

      Test_Support.Assert (Current_Level = Expected_Level,
              "door transition is applied after handling the move");
      Test_Support.Assert (Lives = Settings.Initial_Lives - 1,
              "collision check uses the old level before resetting the level");
      Test_Support.Assert (not Player_Dead
                and then Player_Row = 2
                and then Player_Col = 2,
              "deferred door transition resets the player after move handling");
   end Test_Door_Transition_After_Collision_Check;

   procedure Test_Victory_On_Last_Level is
   begin
      Test_Support.Reset_With_Seed (Seed => 505, Keep_Level => False);
      Test_Support.Clear_Entities;
      Current_Level           := Settings.Max_Levels;
      Balloons (1).Active     := True;
      Balloons (1).Row        := 5;
      Balloons (1).Col        := 5;
      Balloons (1).Death_Tick := 1;

      Game_Logic.Tick;

      Test_Support.Assert (Victory_Screen,
              "clearing the final level sets Victory_Screen");
      Test_Support.Assert (Current_Level = Settings.Max_Levels + 1,
              "victory advances the level counter once");
   end Test_Victory_On_Last_Level;

begin
   Test_Support.Start;

   Test_Tick_Transition_After_Phases;
   Test_Reset_Level_Preserves_Next_Tick;
   Test_Player_Death_Retry_After_Phases;
   Test_Door_Transition_After_Move;
   Test_Door_Transition_After_Collision_Check;
   Test_Victory_On_Last_Level;

   Test_Support.Finish ("Level transition");
exception
   when E : others =>
      Test_Support.Report_Unexpected_Error (E);
end Test_Level_Transition;
