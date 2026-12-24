with Maze; use type Maze.Cell_Type;
with Settings;
with Game_State; use Game_State;
with Game_Logic;
with Test_Support;

procedure Test_Game_Flow is

   function Active_Bomb_Count return Natural is
      Count : Natural := 0;
   begin
      for I in Bombs'Range loop
         if Bombs (I).Active then
            Count := Count + 1;
         end if;
      end loop;
      return Count;
   end Active_Bomb_Count;

   function Bombs_At (R, C : Integer) return Natural is
      Count : Natural := 0;
   begin
      for I in Bombs'Range loop
         if Bombs (I).Active
           and then Bombs (I).Row = R
           and then Bombs (I).Col = C
         then
            Count := Count + 1;
         end if;
      end loop;
      return Count;
   end Bombs_At;

   procedure Prepare_Empty_Board (Seed : Integer) is
   begin
      Test_Support.Reset_With_Seed (Seed => Seed);
      Test_Support.Clear_Entities;
      Test_Support.Fill_Grid (Maze.Empty);
      Player_Row := 5;
      Player_Col := 5;
      Player_Dead := False;
      Player_Death_Tick := 0;
      Score := 0;
      Lives := Settings.Initial_Lives;
      Global_Balloon_Mode := Friendly;
      Mode_Timer := 0;
      Balloon_Tick := 0;
      Pending_Level_Change := No_Pending_Change;
      Victory_Screen := False;
   end Prepare_Empty_Board;

   procedure Test_Move_Player_Blocking is
   begin
      Prepare_Empty_Board (501);
      Grid (5, 6) := Maze.Wall;
      Grid (5, 4) := Maze.Brick;

      Game_Logic.Move_Player (Game_Logic.Right);
      Test_Support.Assert
        (Player_Row = 5 and then Player_Col = 5,
         "Move_Player is blocked by a wall");

      Game_Logic.Move_Player (Game_Logic.Left);
      Test_Support.Assert
        (Player_Row = 5 and then Player_Col = 5,
         "Move_Player is blocked by a brick");
   end Test_Move_Player_Blocking;

   procedure Test_Move_Player_Passable_Cells is
   begin
      Prepare_Empty_Board (502);
      Player_Row := 5;
      Player_Col := 5;
      Game_Logic.Move_Player (Game_Logic.Right);
      Test_Support.Assert
        (Player_Row = 5 and then Player_Col = 6,
         "Move_Player enters an Empty cell");

      Prepare_Empty_Board (503);
      Grid (5, 6) := Maze.Item_Life;
      Game_Logic.Move_Player (Game_Logic.Right);
      Test_Support.Assert
        (Player_Row = 5
           and then Player_Col = 6
           and then Grid (5, 6) = Maze.Empty,
         "Move_Player enters and consumes an Item_Life cell");

      Prepare_Empty_Board (504);
      Grid (5, 6) := Maze.Item_Score;
      Game_Logic.Move_Player (Game_Logic.Right);
      Test_Support.Assert
        (Player_Row = 5
           and then Player_Col = 6
           and then Grid (5, 6) = Maze.Empty,
         "Move_Player enters and consumes an Item_Score cell");

      Prepare_Empty_Board (505);
      Current_Level := Settings.Max_Levels;
      Grid (5, 6) := Maze.Door;
      Game_Logic.Move_Player (Game_Logic.Right);
      Test_Support.Assert
        (Player_Row = 5
           and then Player_Col = 6
           and then Victory_Screen,
         "Move_Player enters a Door cell and finishes the final level");
   end Test_Move_Player_Passable_Cells;

   procedure Test_Move_Player_Balloon_Collision is
   begin
      Prepare_Empty_Board (506);
      Balloons (1).Active     := True;
      Balloons (1).Row        := 5;
      Balloons (1).Col        := 6;
      Balloons (1).Death_Tick := 0;
      Lives := Settings.Initial_Lives;

      Game_Logic.Move_Player (Game_Logic.Right);
      Test_Support.Assert
        (Player_Row = 5
           and then Player_Col = 6
           and then Player_Dead
           and then Lives = Settings.Initial_Lives - 1
           and then Player_Death_Tick = Settings.Player_Death_Ticks,
         "Move_Player into an active balloon costs one life");

      Prepare_Empty_Board (507);
      Balloons (1).Active     := False;
      Balloons (1).Row        := 5;
      Balloons (1).Col        := 6;
      Balloons (1).Death_Tick := 0;
      Lives := Settings.Initial_Lives;

      Game_Logic.Move_Player (Game_Logic.Right);
      Test_Support.Assert
        (Player_Row = 5
           and then Player_Col = 6
           and then not Player_Dead
           and then Lives = Settings.Initial_Lives,
         "Move_Player ignores an inactive balloon");

      Prepare_Empty_Board (508);
      Balloons (1).Active     := True;
      Balloons (1).Row        := 5;
      Balloons (1).Col        := 6;
      Balloons (1).Death_Tick := 5;
      Lives := Settings.Initial_Lives;

      Game_Logic.Move_Player (Game_Logic.Right);
      Test_Support.Assert
        (Player_Row = 5
           and then Player_Col = 6
           and then not Player_Dead
           and then Lives = Settings.Initial_Lives,
         "Move_Player ignores a dying balloon");
   end Test_Move_Player_Balloon_Collision;

   procedure Test_Place_Bomb_Rules is
   begin
      Prepare_Empty_Board (511);
      Player_Row := 5;
      Player_Col := 2;

      Game_Logic.Place_Bomb;
      Test_Support.Assert
        (Active_Bomb_Count = 1
           and then Bombs (1).Active
           and then Bombs (1).Row = 5
           and then Bombs (1).Col = 2
           and then Bombs (1).Timer = Settings.Bomb_Timer_Sec
           and then Bombs (1).Explosion_Tick = 0,
         "Place_Bomb creates a bomb with the configured timer");

      Game_Logic.Place_Bomb;
      Test_Support.Assert
        (Active_Bomb_Count = 1 and then Bombs_At (5, 2) = 1,
         "Place_Bomb forbids a second bomb in the player's cell");

      for I in 2 .. Settings.Max_Bombs loop
         Player_Col := I + 2;
         Game_Logic.Place_Bomb;
      end loop;
      Test_Support.Assert
        (Active_Bomb_Count = Settings.Max_Bombs,
         "Place_Bomb allows up to Max_Bombs active bombs");

      Player_Col := Settings.Max_Bombs + 3;
      Game_Logic.Place_Bomb;
      Test_Support.Assert
        (Active_Bomb_Count = Settings.Max_Bombs
           and then Bombs_At (5, Player_Col) = 0,
         "Place_Bomb does not exceed Max_Bombs");
   end Test_Place_Bomb_Rules;

   procedure Test_Tick_Mode_Switching is
   begin
      Prepare_Empty_Board (521);
      Global_Balloon_Mode := Friendly;
      Mode_Timer := 0;

      for I in 1 .. 20 loop
         Game_Logic.Tick (Second_Elapsed => False);
      end loop;
      Test_Support.Assert
        (Global_Balloon_Mode = Friendly and then Mode_Timer = 0,
         "non-second ticks do not advance the balloon mode timer");

      for I in 1 .. Settings.Mode_Switch_Sec - 1 loop
         Game_Logic.Tick (Second_Elapsed => True);
      end loop;
      Test_Support.Assert
        (Global_Balloon_Mode = Friendly
           and then Mode_Timer = Settings.Mode_Switch_Sec - 1,
         "balloon mode does not switch before Mode_Switch_Sec seconds");

      Game_Logic.Tick (Second_Elapsed => True);
      Test_Support.Assert
        (Global_Balloon_Mode = Hostile and then Mode_Timer = 0,
         "Friendly switches to Hostile after Mode_Switch_Sec seconds");

      for I in 1 .. Settings.Mode_Switch_Sec loop
         Game_Logic.Tick (Second_Elapsed => True);
      end loop;
      Test_Support.Assert
        (Global_Balloon_Mode = Friendly and then Mode_Timer = 0,
         "Hostile switches back to Friendly after Mode_Switch_Sec seconds");
   end Test_Tick_Mode_Switching;

   procedure Test_Tick_Bomb_Timer_And_Explosion is
   begin
      Prepare_Empty_Board (522);
      Player_Row := 10;
      Player_Col := 10;
      Bombs (1) :=
        (Active         => True,
         Row            => 5,
         Col            => 5,
         Timer          => Settings.Bomb_Timer_Sec,
         Explosion_Tick => 0);
      Balloons (1) :=
        (Active     => True,
         Row        => 20,
         Col        => 20,
         Dir_R      => 0,
         Dir_C      => 0,
         Death_Tick => 0);

      Game_Logic.Tick (Second_Elapsed => False);
      Test_Support.Assert
        (Bombs (1).Active
           and then Bombs (1).Timer = Settings.Bomb_Timer_Sec
           and then Bombs (1).Explosion_Tick = 0,
         "non-second tick does not decrement the bomb timer");

      Game_Logic.Tick (Second_Elapsed => True);
      Test_Support.Assert
        (Bombs (1).Active
           and then Bombs (1).Timer = Settings.Bomb_Timer_Sec - 1,
         "second tick decrements the bomb timer");

      for I in 2 .. Settings.Bomb_Timer_Sec loop
         Game_Logic.Tick (Second_Elapsed => True);
      end loop;
      Test_Support.Assert
        (Bombs (1).Active
           and then Bombs (1).Timer = 0
           and then Bombs (1).Explosion_Tick =
             Settings.Explosion_Duration_Ticks - 1,
         "bomb explodes when its timer reaches zero and starts explosion countdown");

      for I in 1 .. Settings.Explosion_Duration_Ticks - 2 loop
         Game_Logic.Tick (Second_Elapsed => False);
      end loop;
      Test_Support.Assert
        (Bombs (1).Active and then Bombs (1).Explosion_Tick = 1,
         "explosion countdown continues while the bomb is active");

      Game_Logic.Tick (Second_Elapsed => False);
      Test_Support.Assert
        (not Bombs (1).Active
           and then Bombs (1).Explosion_Tick = 0
           and then Current_Level = Settings.Initial_Level,
         "bomb deactivates when Explosion_Tick reaches zero");
   end Test_Tick_Bomb_Timer_And_Explosion;

   procedure Test_Tick_Balloon_Death_Countdown is
   begin
      Prepare_Empty_Board (523);
      Player_Row := 10;
      Player_Col := 10;
      Balloons (1) :=
        (Active     => True,
         Row        => 5,
         Col        => 5,
         Dir_R      => 0,
         Dir_C      => 0,
         Death_Tick => 2);
      Balloons (2) :=
        (Active     => True,
         Row        => 20,
         Col        => 20,
         Dir_R      => 0,
         Dir_C      => 0,
         Death_Tick => 0);

      Game_Logic.Tick (Second_Elapsed => False);
      Test_Support.Assert
        (Balloons (1).Active
           and then Balloons (1).Death_Tick = 1
           and then Balloons (2).Active,
         "Tick decrements an active balloon Death_Tick");

      Game_Logic.Tick (Second_Elapsed => False);
      Test_Support.Assert
        (not Balloons (1).Active
           and then Balloons (1).Death_Tick = 0
           and then Balloons (2).Active
           and then Current_Level = Settings.Initial_Level,
         "Tick deactivates a balloon when Death_Tick reaches zero");
   end Test_Tick_Balloon_Death_Countdown;

   procedure Test_Tick_Player_Death_And_Game_Over is
   begin
      Prepare_Empty_Board (524);
      Player_Row := 7;
      Player_Col := 8;
      Lives := 1;

      Game_Logic.Lose_Life;
      Test_Support.Assert
        (Player_Dead
           and then Lives = 0
           and then Player_Death_Tick = Settings.Player_Death_Ticks
           and then not Game_Logic.Is_Game_Over,
         "losing the last life starts death countdown before Game Over");

      for I in 1 .. Settings.Player_Death_Ticks - 1 loop
         Game_Logic.Tick (Second_Elapsed => False);
      end loop;
      Test_Support.Assert
        (Player_Dead
           and then Player_Death_Tick = 1
           and then not Game_Logic.Is_Game_Over,
         "player Death_Tick counts down before Game Over");

      Game_Logic.Tick (Second_Elapsed => False);
      Test_Support.Assert
        (Player_Dead
           and then Player_Death_Tick = 0
           and then Lives = 0
           and then Game_Logic.Is_Game_Over,
         "Game Over begins when player Death_Tick finishes with zero lives");
      Test_Support.Assert
        (Player_Row = 7 and then Player_Col = 8,
         "Game Over does not reset the player position");
   end Test_Tick_Player_Death_And_Game_Over;

   procedure Test_Tick_Balloon_Movement_Frequency is
   begin
      Prepare_Empty_Board (525);
      Player_Row := 5;
      Player_Col := 5;
      Global_Balloon_Mode := Hostile;
      Balloons (1) :=
        (Active     => True,
         Row        => 5,
         Col        => 8,
         Dir_R      => 0,
         Dir_C      => 0,
         Death_Tick => 0);
      Balloon_Tick := 0;

      for I in 1 .. Settings.Balloon_Move_Tick_Rate - 1 loop
         Game_Logic.Tick (Second_Elapsed => False);
      end loop;
      Test_Support.Assert
        (Balloon_Tick = Settings.Balloon_Move_Tick_Rate - 1
           and then Balloons (1).Row = 5
           and then Balloons (1).Col = 8,
         "balloon stays still before Balloon_Move_Tick_Rate ticks");

      Game_Logic.Tick (Second_Elapsed => False);
      Test_Support.Assert
        (Balloon_Tick = 0
           and then Balloons (1).Row = 5
           and then Balloons (1).Col = 7,
         "balloon moves and resets Balloon_Tick on the configured frequency");
   end Test_Tick_Balloon_Movement_Frequency;

   procedure Test_Handle_Restart_Active_Level is
      Should_Reset : Boolean;
   begin
      Test_Support.Reset_With_Seed (Seed => 601);
      Grid (2, 3) := Maze.Wall;
      Player_Row := 7;
      Player_Col := 8;
      Lives := 2;
      Score := 77;
      Global_Balloon_Mode := Hostile;
      Mode_Timer := 3;
      Balloon_Tick := 4;
      Bombs (1) :=
        (Active         => True,
         Row            => 7,
         Col            => 8,
         Timer          => 2,
         Explosion_Tick => 0);

      Should_Reset := Game_Logic.Handle_Restart;
      Test_Support.Assert
        (not Should_Reset,
         "Handle_Restart returns False while restarting an active level");
      Test_Support.Assert
        (Player_Row = 2
           and then Player_Col = 2
           and then not Player_Dead
           and then Grid (2, 3) = Maze.Empty,
         "Handle_Restart restores the active level from backup");
      Test_Support.Assert
        (Lives = 2
           and then Score = 77
           and then not Bombs (1).Active
           and then Global_Balloon_Mode = Friendly
           and then Mode_Timer = 0
           and then Balloon_Tick = 0,
         "Handle_Restart resets level entities but preserves score and lives");
   end Test_Handle_Restart_Active_Level;

   procedure Test_Handle_Restart_After_Death is
      Should_Reset : Boolean;
   begin
      Test_Support.Reset_With_Seed (Seed => 602);
      Grid (2, 3) := Maze.Wall;
      Player_Row := 9;
      Player_Col := 9;
      Player_Dead := True;
      Player_Death_Tick := 0;
      Lives := 2;
      Score := 88;

      Should_Reset := Game_Logic.Handle_Restart;
      Test_Support.Assert
        (not Should_Reset,
         "Handle_Restart returns False after death with remaining lives");
      Test_Support.Assert
        (not Player_Dead
           and then Player_Row = 2
           and then Player_Col = 2
           and then Grid (2, 3) = Maze.Empty,
         "Handle_Restart restores the level after death with remaining lives");
      Test_Support.Assert
        (Lives = 2 and then Score = 88,
         "Handle_Restart after death preserves remaining lives and score");
   end Test_Handle_Restart_After_Death;

   procedure Test_Handle_Restart_Game_Over is
      Should_Reset : Boolean;
   begin
      Test_Support.Reset_With_Seed (Seed => 603);
      Grid (2, 3) := Maze.Wall;
      Player_Row := 9;
      Player_Col := 9;
      Player_Dead := True;
      Player_Death_Tick := 0;
      Lives := 0;
      Score := 123;
      Current_Level := 4;
      Bombs (1) :=
        (Active         => True,
         Row            => 9,
         Col            => 9,
         Timer          => 2,
         Explosion_Tick => 0);
      Global_Balloon_Mode := Hostile;
      Mode_Timer := 3;
      Balloon_Tick := 4;

      Should_Reset := Game_Logic.Handle_Restart;
      Test_Support.Assert
        (Should_Reset,
         "Handle_Restart returns True at Game Over");
      Test_Support.Assert
        (Player_Dead
           and then Player_Death_Tick = 0
           and then Lives = 0
           and then Player_Row = 9
           and then Player_Col = 9
           and then Score = 123
           and then Current_Level = 4,
         "Game Over Handle_Restart leaves player, score, and level unchanged");
      Test_Support.Assert
        (Grid (2, 3) = Maze.Wall
           and then Bombs (1).Active
           and then Global_Balloon_Mode = Hostile
           and then Mode_Timer = 3
           and then Balloon_Tick = 4,
         "Game Over Handle_Restart leaves grid, bombs, and timers unchanged");
   end Test_Handle_Restart_Game_Over;

   procedure Test_Reset_Game_After_Victory is
   begin
      Test_Support.Reset_With_Seed (Seed => 604);
      Test_Support.Clear_Entities;
      Current_Level := Settings.Max_Levels;
      Score := 321;
      Lives := 2;
      Balloons (1).Active     := True;
      Balloons (1).Row        := 5;
      Balloons (1).Col        := 5;
      Balloons (1).Death_Tick := 1;

      Game_Logic.Tick (Second_Elapsed => False);
      Test_Support.Assert
        (Victory_Screen and then Current_Level = Settings.Max_Levels + 1,
         "scenario reaches victory before Reset_Game");

      Test_Support.Fill_Grid (Maze.Wall);
      Level_Backup := Grid;
      Test_Support.Clear_Entities;

      Game_Logic.Reset_Game (Seed => 605, Keep_Level => False);
      Test_Support.Assert
        (Score = 0
           and then Lives = Settings.Initial_Lives
           and then Current_Level = Settings.Initial_Level
           and then not Victory_Screen,
         "Reset_Game after victory resets score, lives, level, and victory flag");
      Test_Support.Assert
        (not Player_Dead and then Player_Row = 2 and then Player_Col = 2,
         "Reset_Game after victory resets the player");
      Test_Support.Assert
        (Grid (2, 2) = Maze.Empty
           and then Test_Support.Same_Grid (Grid, Level_Backup)
           and then Test_Support.Active_Balloon_Count > 0,
         "Reset_Game after victory generates a new level and backup");
   end Test_Reset_Game_After_Victory;

begin
   Test_Support.Start;

   Test_Move_Player_Blocking;
   Test_Move_Player_Passable_Cells;
   Test_Move_Player_Balloon_Collision;
   Test_Place_Bomb_Rules;
   Test_Tick_Mode_Switching;
   Test_Tick_Bomb_Timer_And_Explosion;
   Test_Tick_Balloon_Death_Countdown;
   Test_Tick_Player_Death_And_Game_Over;
   Test_Tick_Balloon_Movement_Frequency;
   Test_Handle_Restart_Active_Level;
   Test_Handle_Restart_After_Death;
   Test_Handle_Restart_Game_Over;
   Test_Reset_Game_After_Victory;

   Test_Support.Finish ("Game flow");
exception
   when E : others =>
      Test_Support.Report_Unexpected_Error (E);
end Test_Game_Flow;
