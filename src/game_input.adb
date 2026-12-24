package body Game_Input is

   function Character_Key (Ch : Character) return Key is
   begin
      return (Kind => Char_Key_Kind, Ch => Ch);
   end Character_Key;

   function Is_Quit_Key (K : Key) return Boolean is
   begin
      return K.Kind = Char_Key_Kind
        and then (K.Ch = 'q' or else K.Ch = 'Q');
   end Is_Quit_Key;

   function Is_Restart_Key (K : Key) return Boolean is
   begin
      return K.Kind = Char_Key_Kind
        and then (K.Ch = 'r' or else K.Ch = 'R');
   end Is_Restart_Key;

   function Is_Confirm_Key (K : Key) return Boolean is
   begin
      return K.Kind = Char_Key_Kind
        and then (K.Ch = ' '
                    or else K.Ch = ASCII.LF
                    or else K.Ch = ASCII.CR);
   end Is_Confirm_Key;

   function Is_Space_Key (K : Key) return Boolean is
   begin
      return K.Kind = Char_Key_Kind and then K.Ch = ' ';
   end Is_Space_Key;

   function Is_Resize_Key (K : Key) return Boolean is
   begin
      return K.Kind = Resize_Key_Kind;
   end Is_Resize_Key;

   function To_Player_Action (K : Key) return Player_Action is
   begin
      if K.Kind = Up_Key_Kind
        or else (K.Kind = Char_Key_Kind
                   and then (K.Ch = 'w' or else K.Ch = 'W'))
      then
         return Move_Up;
      elsif K.Kind = Down_Key_Kind
        or else (K.Kind = Char_Key_Kind
                   and then (K.Ch = 's' or else K.Ch = 'S'))
      then
         return Move_Down;
      elsif K.Kind = Left_Key_Kind
        or else (K.Kind = Char_Key_Kind
                   and then (K.Ch = 'a' or else K.Ch = 'A'))
      then
         return Move_Left;
      elsif K.Kind = Right_Key_Kind
        or else (K.Kind = Char_Key_Kind
                   and then (K.Ch = 'd' or else K.Ch = 'D'))
      then
         return Move_Right;
      elsif K.Kind = Char_Key_Kind and then K.Ch = ' ' then
         return Place_Bomb;
      else
         return No_Action;
      end if;
   end To_Player_Action;

end Game_Input;
