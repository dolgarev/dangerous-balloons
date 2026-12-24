with Ada.Calendar; use type Ada.Calendar.Time;
with Ada.Command_Line;
with Ada.Exceptions;
with Ada.Text_IO; use Ada.Text_IO;

with Maze;
with Settings;
with Game_State; use Game_State;
with Game_Logic;

procedure Test_Level_Transition is
   Failures : Natural := 0;

   procedure Assert (Condition : Boolean; Message : String) is
   begin
      if Condition then
         Put_Line ("PASS: " & Message);
      else
         Failures := Failures + 1;
         Put_Line ("FAIL: " & Message);
      end if;
   end Assert;

   procedure Clear_Entities is
   begin
      for I in Bombs'Range loop
         Bombs (I) := (Active => False, Row => 0, Col => 0,
                       Timer => 0, Explosion_Tick => 0);
      end loop;
      for I in Balloons'Range loop
         Balloons (I) :=
           (Active => False, Row => 0, Col => 0,
            Dir_R => 0, Dir_C => 0, Death_Tick => 0);
      end loop;
   end Clear_Entities;

   function Active_Balloon_Count return Natural is
      Count : Natural := 0;
   begin
      for I in Balloons'Range loop
         if Balloons (I).Active then
            Count := Count + 1;
         end if;
      end loop;
      return Count;
   end Active_Balloon_Count;

   procedure Test_Tick_Transition_After_Phases is
      Expected_Level : constant Integer := Settings.Initial_Level + 1;
      Scheduled_Tick : constant Ada.Calendar.Time :=
        Ada.Calendar.Clock + 5.0;
   begin
      Game_Logic.Reset_Game (Seed => 101, Keep_Level => False);
      Clear_Entities;
      Next_Tick               := Scheduled_Tick;
      Balloons (1).Active     := True;
      Balloons (1).Row        := 5;
      Balloons (1).Col        := 5;
      Balloons (1).Death_Tick := 1;

      Game_Logic.Tick;

      Assert (Current_Level = Expected_Level,
              "Tick advances to the next level");
      Assert (not Player_Dead
                and then Player_Row = 2
                and then Player_Col = 2,
              "new level starts with a live player at the start cell");
      Assert (Balloon_Tick = 0,
              "remaining Tick phases do not run after the level transition");
      Assert (Active_Balloon_Count > 0,
              "new level spawns balloons");
      Assert (Next_Tick = Scheduled_Tick,
              "level transition preserves the main loop tick schedule");
   end Test_Tick_Transition_After_Phases;

   procedure Test_Reset_Level_Preserves_Next_Tick is
      Scheduled_Tick : constant Ada.Calendar.Time :=
        Ada.Calendar.Clock + 5.0;
   begin
      Game_Logic.Reset_Game (Seed => 606, Keep_Level => False);
      Next_Tick := Scheduled_Tick;

      Game_Logic.Reset_Level;

      Assert (Next_Tick = Scheduled_Tick,
              "Reset_Level preserves the main loop tick schedule");
   end Test_Reset_Level_Preserves_Next_Tick;

   procedure Test_Player_Death_Retry_After_Phases is
   begin
      Game_Logic.Reset_Game (Seed => 202, Keep_Level => False);
      Clear_Entities;
      Player_Dead       := True;
      Player_Death_Tick := 1;
      Player_Row        := 7;
      Player_Col        := 7;
      Lives             := 2;
      Balloon_Tick      := 0;

      Game_Logic.Tick;

      Assert (not Player_Dead
                and then Player_Row = 2
                and then Player_Col = 2,
              "death animation restart restores the player position");
      Assert (Lives = 2,
              "death animation restart keeps remaining lives");
      Assert (Balloon_Tick = 0,
              "remaining Tick phases do not run after the retry reset");
   end Test_Player_Death_Retry_After_Phases;

   procedure Test_Door_Transition_After_Move is
      Expected_Level : constant Integer := Settings.Initial_Level + 1;
   begin
      Game_Logic.Reset_Game (Seed => 303, Keep_Level => False);
      Clear_Entities;
      Player_Row  := 2;
      Player_Col  := 2;
      Lives       := Settings.Initial_Lives;
      Grid (2, 3) := Maze.Door;

      Game_Logic.Move_Player (Game_Logic.Right);

      Assert (Current_Level = Expected_Level,
              "entering the door advances to the next level");
      Assert (not Player_Dead
                and then Player_Row = 2
                and then Player_Col = 2,
              "door transition resets the player");
      Assert (Active_Balloon_Count > 0,
              "door transition spawns balloons on the new level");
   end Test_Door_Transition_After_Move;

   procedure Test_Door_Transition_After_Collision_Check is
      Expected_Level : constant Integer := Settings.Initial_Level + 1;
   begin
      Game_Logic.Reset_Game (Seed => 404, Keep_Level => False);
      Clear_Entities;
      Player_Row  := 2;
      Player_Col  := 2;
      Lives       := Settings.Initial_Lives;
      Grid (2, 3) := Maze.Door;
      Balloons (1).Active     := True;
      Balloons (1).Row        := 2;
      Balloons (1).Col        := 3;
      Balloons (1).Death_Tick := 0;

      Game_Logic.Move_Player (Game_Logic.Right);

      Assert (Current_Level = Expected_Level,
              "door transition is applied after handling the move");
      Assert (Lives = Settings.Initial_Lives - 1,
              "collision check uses the old level before resetting the level");
      Assert (not Player_Dead
                and then Player_Row = 2
                and then Player_Col = 2,
              "deferred door transition resets the player after move handling");
   end Test_Door_Transition_After_Collision_Check;

   procedure Test_Victory_On_Last_Level is
   begin
      Game_Logic.Reset_Game (Seed => 505, Keep_Level => False);
      Clear_Entities;
      Current_Level           := Settings.Max_Levels;
      Balloons (1).Active     := True;
      Balloons (1).Row        := 5;
      Balloons (1).Col        := 5;
      Balloons (1).Death_Tick := 1;

      Game_Logic.Tick;

      Assert (Victory_Screen,
              "clearing the final level sets Victory_Screen");
      Assert (Current_Level = Settings.Max_Levels + 1,
              "victory advances the level counter once");
   end Test_Victory_On_Last_Level;

begin
   Test_Tick_Transition_After_Phases;
   Test_Reset_Level_Preserves_Next_Tick;
   Test_Player_Death_Retry_After_Phases;
   Test_Door_Transition_After_Move;
   Test_Door_Transition_After_Collision_Check;
   Test_Victory_On_Last_Level;

   if Failures = 0 then
      Put_Line ("All level transition tests passed.");
   else
      Put_Line
        ("Level transition tests failed: " &
         Integer'Image (Failures));
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
exception
   when E : others =>
      Put_Line
        ("Unexpected test error: " &
         Ada.Exceptions.Exception_Information (E));
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
end Test_Level_Transition;
