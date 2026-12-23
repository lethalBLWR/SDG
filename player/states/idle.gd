class_name PlayerStateIdle extends PlayerState


#what happens when the state is initialized?
func init() -> void:
	pass


#what happens when we enter this state?
func enter() -> void:
	#Play animation
	player.animation_player.play( "Idle" )

	player.jump_count = 0
	player.dash_count = 0


#what happens when we exit this state?
func exit() -> void:
	pass


#what happens when an input is pressed?
func handle_input(_event : InputEvent) -> PlayerState:
	if(_event.is_action_pressed("dash") && player._can_dash()):
		return dash

	if(_event.is_action_pressed("attack")):
		return attack

	if(_event.is_action_pressed("rewind")):
		return rewind

	if(_event.is_action_pressed("jump")):
		return jump

	if(_event.is_action_pressed("down") && player.can_drop_through()):
		player.drop_through()
		return fall

	return next_state


#what happens each process tick of this state?
func process(_delta: float) -> PlayerState:
	if(player.direction.x != 0):
		return run
	elif(player.direction.y > 0.5 && player.can_drop_through()):
		player.drop_through()
		return fall

	return next_state


#what happens each physics_process tick of this state?
func physics_process(_delta: float) -> PlayerState:
	player.velocity.x = 0
	if(player.is_on_floor() == false):
		return fall
	return next_state
