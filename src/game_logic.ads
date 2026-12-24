package Game_Logic is

   type Direction is (Up, Down, Left, Right);

   procedure Reset_Game (Seed : Integer; Keep_Level : Boolean := False);
   procedure Reset_Game (Keep_Level : Boolean := False);
   procedure Reset_Level (New_Layout : Boolean := True);
   procedure Spawn_Balloons;
   procedure Lose_Life;
   procedure Move_Player (Dir : Direction);
   procedure Place_Bomb;
   procedure Tick (Second_Elapsed : Boolean := False);
   function Handle_Restart return Boolean;
   function Is_Game_Over return Boolean;
   procedure Move_Balloons;
   procedure Check_Level_Cleared;
   procedure Handle_Player_Collision;
   procedure Check_Explosion_Damage (B_Idx : Integer);
   procedure Explode_Bomb (B_Idx : Integer);

end Game_Logic;
