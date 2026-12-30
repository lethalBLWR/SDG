class_name PlayerStateGround extends PlayerState


#region / export variables
# Speed of the "Landing" animation
@export_range(0.1, 3.0, 0.05, "seconds") var animation_speed : float = 1.0
#endregion


#what happens when the state is initialized?
func init() -> void:
	pass


#what happens when we enter this state?
func enter() -> void:
	# Hard landings skip Idle, so give the jumps and dash back here too
	player.jump_count = 0
	player.dash_count = 0

	# "Land" must have looping OFF so it stops on its own when finished
	player.animation_player.play("Landing", -1, animation_speed)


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

	# Allow jumping out of the landing early
	if(_event.is_action_pressed("jump")):
		return jump

	return next_state


#what happens each process tick of this state?
func process(_delta: float) -> PlayerState:
	# Allow running out of the landing early
	if(player.direction.x != 0):
		return run

	# Non-looping animation stopped = landing finished
	if(!player.animation_player.is_playing()):
		return idle

	return next_state


#what happens each physics_process tick of this state?
func physics_process(_delta: float) -> PlayerState:
	# Stop sliding while the landing plays
	player.velocity.x = 0

	# Walked or pushed off a ledge mid-landing
	if(!player.is_on_floor()):
		return fall

	return next_state
