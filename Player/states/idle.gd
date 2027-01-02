class_name PlayerStateIdle extends PlayerState


#what happens when we enter this state?
func enter() -> void:
	#Play animation
	player.animation_player.play( "Idle" )

	player.jump_count = 0
	player.dash_count = 0


#what happens when an input is pressed?
func handle_input(_event : InputEvent) -> PlayerState:
	var action_state : PlayerState = get_action_state(_event)
	if(action_state):
		return action_state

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
