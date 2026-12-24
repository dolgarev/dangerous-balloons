package Game_Input is

   type Key_Kind is
     (No_Key_Kind, Resize_Key_Kind, Up_Key_Kind, Down_Key_Kind,
      Left_Key_Kind, Right_Key_Kind, Char_Key_Kind);

   type Key is record
      Kind : Key_Kind := No_Key_Kind;
      Ch   : Character := ASCII.NUL;
   end record;

   Key_None   : constant Key := (Kind => No_Key_Kind, Ch => ASCII.NUL);
   Key_Resize : constant Key := (Kind => Resize_Key_Kind, Ch => ASCII.NUL);
   Key_Up     : constant Key := (Kind => Up_Key_Kind, Ch => ASCII.NUL);
   Key_Down   : constant Key := (Kind => Down_Key_Kind, Ch => ASCII.NUL);
   Key_Left   : constant Key := (Kind => Left_Key_Kind, Ch => ASCII.NUL);
   Key_Right  : constant Key := (Kind => Right_Key_Kind, Ch => ASCII.NUL);

   type Player_Action is
     (No_Action, Move_Up, Move_Down, Move_Left, Move_Right, Place_Bomb);

   function Character_Key (Ch : Character) return Key;
   function Is_Quit_Key (K : Key) return Boolean;
   function Is_Restart_Key (K : Key) return Boolean;
   function Is_Confirm_Key (K : Key) return Boolean;
   function Is_Space_Key (K : Key) return Boolean;
   function Is_Resize_Key (K : Key) return Boolean;
   function To_Player_Action (K : Key) return Player_Action;

end Game_Input;
