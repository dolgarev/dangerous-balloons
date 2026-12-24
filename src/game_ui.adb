with Terminal_Interface.Curses; use Terminal_Interface.Curses;
with Terminal_Interface.Curses_Constants;
with Settings;                  use Settings;
with Maze;                      use Maze;
with Game_State;                use Game_State;
with Ada.Strings.Fixed;

package body Game_UI is

   Colors_Initialized : Boolean := False;

   procedure Set_Attributes
     (Color : Color_Pair := Color_Pair'First;
      Blink : Boolean := False;
      Reverse_Video : Boolean := False)
   is
      Effective_Color : constant Color_Pair :=
        (if Colors_Initialized then Color else Color_Pair'First);
   begin
      Set_Character_Attributes
        (Standard_Window,
         Attr  => (Reverse_Video => Reverse_Video,
                   Blink         => Blink,
                   others        => False),
         Color => Effective_Color);
   end Set_Attributes;

   procedure Draw_Text_Clipped
     (Row : Line_Position; Start_Col : Integer; Text : String)
   is
      L_Count      : Line_Count;
      C_Count      : Column_Count;
      Max_Col      : Integer;
      Visible_Col  : Integer;
      First_Offset : Integer;
      Last_Offset  : Integer;
   begin
      if Text'Length = 0 then
         return;
      end if;

      Get_Size (Standard_Window, L_Count, C_Count);

      if Row < 0 or else Row >= Line_Position (L_Count) then
         return;
      end if;

      Max_Col := Integer (C_Count) - 1;
      if Row = Line_Position (L_Count) - 1 then
         Max_Col := Max_Col - 1;
      end if;

      if Max_Col < 0 or else Start_Col > Max_Col then
         return;
      end if;

      Visible_Col  := Integer'Max (0, Start_Col);
      First_Offset := Integer'Max (0, -Start_Col);
      Last_Offset  :=
        Integer'Min (Text'Length - 1, Max_Col - Start_Col);

      if First_Offset > Last_Offset then
         return;
      end if;

      declare
         First_Index : constant Positive := Text'First + First_Offset;
         Last_Index  : constant Positive := Text'First + Last_Offset;
      begin
         Move_Cursor
           (Standard_Window, Row, Column_Position (Visible_Col));
         Add (Standard_Window, Text (First_Index .. Last_Index));
      end;
   end Draw_Text_Clipped;

   function Is_Quit_Key (Key : Key_Code) return Boolean is
   begin
      return Key = Character'Pos ('q') or else Key = Character'Pos ('Q');
   end Is_Quit_Key;

   function Pad (V : Integer; N : Positive) return String is
      use Ada.Strings.Fixed;
      use Ada.Strings;
      S : constant String := Trim (V'Image, Both);
   begin
      if S'Length >= N then
         return S;
      else
         return [1 .. N - S'Length => '0'] & S;
      end if;
   end Pad;

   procedure Center_Text (Row : Line_Position; Text : String) is
      L_S : Line_Count;
      C_S : Column_Count;
      Col : Integer;
   begin
      Get_Size (Standard_Window, L_S, C_S);
      if Row >= 0 and then Row < Line_Position (L_S) then
         Col := Integer'Max (0, (Integer (C_S) - Text'Length) / 2);
         Draw_Text_Clipped (Row, Col, Text);
      end if;
   end Center_Text;

   function Cell_Visible
     (L_Off : Line_Position; C_Off : Column_Position;
      R, C : Integer;
      L_Count : Line_Count; C_Count : Column_Count) return Boolean
   is
   begin
      return (Integer (L_Off) + (R - 1) < Integer (L_Count))
        and then (Integer (C_Off) + (C - 1) < Integer (C_Count));
   end Cell_Visible;

   procedure Move_To_Cell
     (L_Off : Line_Position; C_Off : Column_Position; R, C : Integer)
   is
   begin
      Move_Cursor
        (Standard_Window,
         L_Off + Line_Position (R - 1),
         C_Off + Column_Position (C - 1));
   end Move_To_Cell;

   procedure Draw_Cell
     (L_Off : Line_Position; C_Off : Column_Position;
      L_Count : Line_Count; C_Count : Column_Count;
      R, C : Integer;
      Text : String;
      Color : Color_Pair;
      Blink : Boolean := False;
      Reverse_Video : Boolean := False)
   is
   begin
      if Cell_Visible (L_Off, C_Off, R, C, L_Count, C_Count)
        and then not
          (L_Off + Line_Position (R - 1) = Line_Position (L_Count) - 1
           and then C_Off + Column_Position (C - 1) =
             Column_Position (C_Count) - 1)
      then
         Move_To_Cell (L_Off, C_Off, R, C);
         Set_Attributes
           (Color         => Color,
            Blink         => Blink,
            Reverse_Video => Reverse_Video);
         Add (Standard_Window, Text);
      end if;
   end Draw_Cell;

   procedure Draw_Message
     (L_Off : Line_Position; C_Off : Column_Position;
      L_Count : Line_Count; C_Count : Column_Count;
      Row_Offset : Integer;
      Text : String;
      Color : Color_Pair;
      Blink : Boolean := False)
   is
      Row           : constant Line_Position :=
        L_Off + Line_Position (Row_Offset);
      Maze_Left     : constant Integer := Integer (C_Off);
      Maze_Right    : constant Integer :=
        Integer'Min (Integer (C_Count), Maze_Left + Maze.Max_Cols);
      Visible_Width : constant Integer :=
        Integer'Max (0, Maze_Right - Maze_Left);
      Start_Col     : constant Integer :=
        Maze_Left + Integer'Max (0, (Visible_Width - Text'Length) / 2);
   begin
      if Row >= 0 and then Row < Line_Position (L_Count)
        and then Visible_Width > 0
      then
         Set_Attributes (Color => Color, Blink => Blink);
         Draw_Text_Clipped (Row, Start_Col, Text);
      end if;
   end Draw_Message;

   procedure Draw_Status_Line
     (L_Off : Line_Position; L_Count : Line_Count; C_Count : Column_Count)
   is
      Status    : constant String :=
        " LEVEL: " & Pad (Current_Level, 2) & "   SCORE: " &
        Pad (Score, 5) & "   LIVES: " & Pad (Lives, 2) & " ";
      Row       : constant Line_Position :=
        L_Off + Line_Position (Maze.Max_Rows + 1);
      Start_Col : constant Integer :=
        Integer'Max (0, (Integer (C_Count) - Status'Length) / 2);
   begin
      if Row >= 0 and then Row < Line_Position (L_Count) then
         Set_Attributes (Color => Color_Status_ID);
         Draw_Text_Clipped (Row, Start_Col, Status);
      end if;
   end Draw_Status_Line;

   procedure Initialize_Colors is
   begin
      Colors_Initialized := False;
      if not Has_Colors then
         return;
      end if;

      begin
         Start_Color;
         Init_Pair (Color_Wall_ID, White, Blue);
         Init_Pair (Color_Brick_ID, Yellow, Blue);
         Init_Pair (Color_Empty_ID, Green, Black);
         Init_Pair (Color_Player_ID, Cyan, Black);
         Init_Pair (Color_Bomb_ID, White, Red);
         Init_Pair (Color_Dead_ID, White, Red);
         Init_Pair (Color_Balloon_F_ID, Magenta, Black);
         Init_Pair (Color_Balloon_H_ID, Red, Black);
         Init_Pair (Color_Balloon_D_ID, White, Black);
         Init_Pair (Color_Status_ID, White, Black);
         Init_Pair (Color_Item_Life_ID, Green, Blue);
         Init_Pair (Color_Item_Score_ID, Yellow, Blue);
         Init_Pair (Color_Door_ID, White, Blue);
         Colors_Initialized := True;
      exception
         when others =>
            Colors_Initialized := False;
      end;
   end Initialize_Colors;

   procedure Draw_Splash is
      L_S   : Line_Count;
      C_S   : Column_Count;
      Row   : Line_Position;
      -- ASCII art width (max line width)
      Art_W : constant Integer := 56;
      Col_A : Column_Position;

      procedure Safe_Print (R_Off : Integer; Text : String) is
         Target_Row : constant Line_Position := Row + Line_Position (R_Off);
      begin
         Draw_Text_Clipped (Target_Row, Integer (Col_A), Text);
      end Safe_Print;
   begin
      Get_Size (Standard_Window, L_S, C_S);
      Row   := Line_Position (Integer'Max (0, Integer (L_S) / 2 - 8));
      Col_A :=
        Column_Position
          (if Integer (C_S) > Art_W then (Integer (C_S) - Art_W) / 2 else 0);

      Erase (Standard_Window);

      Set_Attributes (Color => Color_Balloon_H_ID);
      Safe_Print (0, "  ____");
      Safe_Print (1, " |  _ \  __ _ _ __   __ _  ___ _ __ ___  _   _ ___");
      Safe_Print (2, " | | | |/ _` | '_ \ / _` |/ _ \ '__/ _ \| | | / __|");
      Safe_Print (3, " | |_| | (_| | | | | (_| |  __/ | | (_) | |_| \__ \");
      Safe_Print (4, " |____/ \__,_|_| |_|\__, |\___|_|  \___/ \__,_|___/");
      Safe_Print (5, "                    |___/");
      Safe_Print (6, "        ____        _ _");
      Safe_Print (7, "       |  _ \      | | |");
      Safe_Print (8, "       | |_) | __ _| | | ___   ___  _ __  ___");
      Safe_Print (9, "       |  _ < / _` | | |/ _ \ / _ \| '_ \/ __|");
      Safe_Print (10, "       | |_) | (_| | | | (_) | (_) | | | \__ \");
      Safe_Print (11, "       |____/ \__,_|_|_|\___/ \___/|_| |_|___/");

      Set_Attributes (Color => Color_Player_ID);
      Center_Text (Row + 13, "CONTROLS:");
      Center_Text (Row + 14, "  Arrows / WASD - Move your hero (@)");
      Center_Text (Row + 15, "  Space         - Place a bomb (*)");

      Set_Attributes (Color => Color_Balloon_F_ID);
      Center_Text (Row + 17, "GOAL: Destroy all balloons to advance!");

      Set_Attributes (Color => Color_Status_ID);
      Center_Text (Row + 19, "Q - Quit   R - Restart Level");

      Set_Attributes (Color => Color_Wall_ID);
      Center_Text (Row + 21, ">>>  Press any key to start  <<<");

      Refresh (Standard_Window);
   end Draw_Splash;

   procedure Draw_Level_Selection
     (Row : Line_Position; Current_Selection : Integer)
   is
   begin
      Erase (Standard_Window);

      Set_Attributes (Color => Color_Balloon_H_ID);
      Center_Text (Row, "  S E L E C T   L E V E L  ");

      Set_Attributes (Color => Color_Player_ID);
      Center_Text
        (Row + 2,
         "Choose starting level (1-" & Pad (Settings.Max_Levels, 2) & ")");

      Set_Attributes (Color => Color_Dead_ID);
      Center_Text
        (Row + 4, ">>>  Level " & Pad (Current_Selection, 2) & "  <<<");

      Set_Attributes (Color => Color_Status_ID);
      Center_Text
        (Row + 6,
         "Arrows/WASD - Select   SPACE/ENTER - Confirm   Q - Quit");

      Refresh (Standard_Window);
   end Draw_Level_Selection;

   procedure Handle_Selection_Key
     (Key : Key_Code; Current_Selection : in out Integer; Done : out Boolean)
   is
   begin
      Done := False;

      if Key = Terminal_Interface.Curses_Constants.ERR
        or else Key = Key_Resize
      then
         return;
      end if;

      if Is_Quit_Key (Key) then
         Quit_Requested := True;
         Done := True;
         return;
      end if;

      case Key is
         when Key_Cursor_Up | Key_Cursor_Right | Character'Pos ('w') |
           Character'Pos ('W') | Character'Pos ('d') |
           Character'Pos ('D') =>
            if Current_Selection < Settings.Max_Levels then
               Current_Selection := Current_Selection + 1;
            else
               Current_Selection := 1;
            end if;
         when Key_Cursor_Down | Key_Cursor_Left | Character'Pos ('s') |
           Character'Pos ('S') | Character'Pos ('a') |
           Character'Pos ('A') =>
            if Current_Selection > 1 then
               Current_Selection := Current_Selection - 1;
            else
               Current_Selection := Settings.Max_Levels;
            end if;
         when Character'Pos (' ') | Character'Pos (ASCII.LF) |
           Character'Pos (ASCII.CR) =>
            Current_Level := Current_Selection;
            Done := True;
         when others =>
            null;
      end case;
   end Handle_Selection_Key;

   procedure Show_Level_Selection is
      L_S               : Line_Count;
      C_S               : Column_Count;
      Row               : Line_Position;
      Current_Selection : Integer := 1;
   begin
      if Quit_Requested then
         return;
      end if;

      Set_Timeout_Mode (Standard_Window, Blocking, 0);

      loop
         Get_Size (Standard_Window, L_S, C_S);
         Row := Line_Position (Integer'Max (0, Integer (L_S) / 2 - 4));
         Draw_Level_Selection (Row, Current_Selection);

         declare
            Key  : constant Key_Code := Get_Keystroke (Standard_Window);
            Done : Boolean;
         begin
            Handle_Selection_Key (Key, Current_Selection, Done);
            exit when Done;
         end;
      end loop;
   end Show_Level_Selection;

   procedure Draw_Maze
     (L_Off : Line_Position; C_Off : Column_Position;
      L_Count : Line_Count; C_Count : Column_Count)
   is
   begin
      for R in 1 .. Maze.Max_Rows loop
         for C in 1 .. Maze.Max_Cols loop
            case Grid (R, C) is
               when Maze.Wall =>
                  Draw_Cell
                    (L_Off, C_Off, L_Count, C_Count, R, C,
                     String'[1 => Settings.Char_Wall], Color_Wall_ID);
               when Maze.Brick =>
                  Draw_Cell
                    (L_Off, C_Off, L_Count, C_Count, R, C,
                     String'[1 => Settings.Char_Brick], Color_Brick_ID);
               when Maze.Empty =>
                  Draw_Cell
                    (L_Off, C_Off, L_Count, C_Count, R, C,
                     " ", Color_Empty_ID);
               when Maze.Item_Life =>
                  Draw_Cell
                    (L_Off, C_Off, L_Count, C_Count, R, C,
                     String'[1 => Settings.Char_Item_Life],
                     Color_Item_Life_ID);
               when Maze.Item_Score =>
                  Draw_Cell
                    (L_Off, C_Off, L_Count, C_Count, R, C,
                     String'[1 => Settings.Char_Item_Score],
                     Color_Item_Score_ID);
               when Maze.Door =>
                  Draw_Cell
                    (L_Off, C_Off, L_Count, C_Count, R, C,
                     String'[1 => Settings.Char_Door],
                     Color_Door_ID, Blink => True);
            end case;
         end loop;
      end loop;
   end Draw_Maze;

   procedure Draw_Explosions
     (L_Off : Line_Position; C_Off : Column_Position;
      L_Count : Line_Count; C_Count : Column_Count)
   is
   begin
      for I in Bombs'Range loop
         if Bombs (I).Active and then Bombs (I).Explosion_Tick > 0 then
            for Offset of Maze.Explosion_Offsets loop
               declare
                  TR : constant Integer := Bombs (I).Row + Offset.DR;
                  TC : constant Integer := Bombs (I).Col + Offset.DC;
               begin
                  if Maze.In_Bounds (TR, TC)
                    and then Grid (TR, TC) /= Maze.Wall
                  then
                     Draw_Cell
                       (L_Off, C_Off, L_Count, C_Count, TR, TC,
                        String'[1 => Settings.Char_Explosion],
                        Color_Bomb_ID, Blink => True, Reverse_Video => True);
                  end if;
               end;
            end loop;
            Set_Attributes (Color => Color_Empty_ID);
         end if;
      end loop;
   end Draw_Explosions;

   procedure Draw_Bombs
     (L_Off : Line_Position; C_Off : Column_Position;
      L_Count : Line_Count; C_Count : Column_Count)
   is
      function Timer_Char (Timer : Integer) return Character is
         Clamped : constant Integer :=
           Integer'Max (0, Integer'Min (9, Timer));
      begin
         return Character'Val (Character'Pos ('0') + Clamped);
      end Timer_Char;
   begin
      for I in Bombs'Range loop
         if Bombs (I).Active and then Bombs (I).Explosion_Tick = 0 then
            Draw_Cell
              (L_Off, C_Off, L_Count, C_Count,
               Bombs (I).Row, Bombs (I).Col,
               String'[1 => Timer_Char (Bombs (I).Timer)],
               Color_Bomb_ID);
         end if;
      end loop;
   end Draw_Bombs;

   procedure Draw_Balloons
     (L_Off : Line_Position; C_Off : Column_Position;
      L_Count : Line_Count; C_Count : Column_Count)
   is
   begin
      for I in Balloons'Range loop
         if Balloons (I).Active then
            if Balloons (I).Death_Tick > 0 then
               Draw_Cell
                 (L_Off, C_Off, L_Count, C_Count,
                  Balloons (I).Row, Balloons (I).Col,
                  String'[1 => Settings.Char_Balloon],
                  Color_Balloon_D_ID, Blink => True);
            elsif Global_Balloon_Mode = Friendly then
               Draw_Cell
                 (L_Off, C_Off, L_Count, C_Count,
                  Balloons (I).Row, Balloons (I).Col,
                  String'[1 => Settings.Char_Balloon],
                  Color_Balloon_F_ID);
            else
               Draw_Cell
                 (L_Off, C_Off, L_Count, C_Count,
                  Balloons (I).Row, Balloons (I).Col,
                  String'[1 => Settings.Char_Balloon],
                  Color_Balloon_H_ID);
            end if;
         end if;
      end loop;
   end Draw_Balloons;

   procedure Draw_Player
     (L_Off : Line_Position; C_Off : Column_Position;
      L_Count : Line_Count; C_Count : Column_Count)
   is
   begin
      if Player_Dead then
         if Player_Death_Tick > 0 then
            Draw_Cell
              (L_Off, C_Off, L_Count, C_Count,
               Player_Row, Player_Col,
               String'[1 => Settings.Char_Dead_Player],
               Color_Dead_ID, Blink => True);
         end if;
      else
         Draw_Cell
           (L_Off, C_Off, L_Count, C_Count,
            Player_Row, Player_Col,
            String'[1 => Settings.Char_Player],
            Color_Player_ID);
      end if;
   end Draw_Player;

   procedure Draw_Game_Over
     (L_Off : Line_Position; C_Off : Column_Position;
      L_Count : Line_Count; C_Count : Column_Count)
   is
   begin
      if Player_Dead and then Lives = 0 then
         Draw_Message
           (L_Off, C_Off, L_Count, C_Count, Maze.Max_Rows,
            "  GAME OVER  ", Color_Dead_ID, Blink => True);

         if Player_Death_Tick = 0 then
            Draw_Message
              (L_Off, C_Off, L_Count, C_Count, Maze.Max_Rows + 1,
               "PRESS SPACE TO RESTART", Color_Status_ID);
         end if;
      end if;
   end Draw_Game_Over;

   procedure Draw_Frame is
      L_Count : Line_Count;
      C_Count : Column_Count;
   begin
      Get_Size (Standard_Window, L_Count, C_Count);
      Erase (Standard_Window);

      declare
         L_Off : Line_Position   :=
           Line_Position (Integer (L_Count) - (Maze.Max_Rows + 2)) / 2;
         C_Off : Column_Position :=
           Column_Position (Integer (C_Count) - Maze.Max_Cols) / 2;
      begin
         if L_Off < 0 then
            L_Off := 0;
         end if;
         if C_Off < 0 then
            C_Off := 0;
         end if;

         Draw_Maze (L_Off, C_Off, L_Count, C_Count);
         Draw_Explosions (L_Off, C_Off, L_Count, C_Count);
         Draw_Bombs (L_Off, C_Off, L_Count, C_Count);
         Draw_Balloons (L_Off, C_Off, L_Count, C_Count);
         Draw_Player (L_Off, C_Off, L_Count, C_Count);
         Draw_Game_Over (L_Off, C_Off, L_Count, C_Count);

         if not (Player_Dead and then Lives = 0
                 and then Player_Death_Tick = 0)
         then
            Draw_Status_Line (L_Off, L_Count, C_Count);
         end if;
      end;
      Refresh (Standard_Window);
   end Draw_Frame;

   procedure Draw_Victory is
      L_Count : Line_Count;
      C_Count : Column_Count;
      L_Off   : Line_Position;
      Row     : Line_Position;
      M1      : constant String := "  C O N G R A T U L A T I O N S !  ";
      M2      : constant String :=
        "  YOU CLEARED ALL " &
        Ada.Strings.Fixed.Trim (Settings.Max_Levels'Image, Ada.Strings.Both) &
        " LEVELS!  ";
      M3      : constant String := "  PRESS SPACE TO RESTART  ";
   begin
      Get_Size (Standard_Window, L_Count, C_Count);
      Erase (Standard_Window);

      Row := Line_Position (Integer'Max (0, Integer (L_Count) / 2 - 2));

      Set_Attributes (Color => Color_Balloon_F_ID);
      Center_Text (Row, M1);
      Center_Text (Row + 1, M2);

      Set_Attributes (Color => Color_Player_ID, Blink => True);
      Center_Text (Row + 3, M3);

      L_Off :=
        Line_Position (Integer (L_Count) - (Maze.Max_Rows + 2)) / 2;
      if L_Off < 0 then
         L_Off := 0;
      end if;

      Draw_Status_Line (L_Off, L_Count, C_Count);

      Refresh (Standard_Window);
   end Draw_Victory;

end Game_UI;
