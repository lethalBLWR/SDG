class_name PlayerStatePostFall extends PlayerStateFall

@export_range(0.1, 3.0, 0.05, "seconds") var loop_speed : float = 1.0


## Overrides Fall.enter(): plays the looping animation instead of pausing "Jump"
func enter() -> void:
	# Runs Fall's version of enter and then this enter function
	super()
	player.animation_player.play("PostFall", -1, loop_speed)
	coyote_timer = 0
	# Fall and PostFall are separate nodes with their own buffer_timer,
	# so keep a jump that was buffered during Fall
	if player.previous_state == fall:
		buffer_timer = fall.buffer_timer


## Overrides Fall.process(): counts down the buffer but skips set_jump_frame()
func process(_delta: float) -> PlayerState:
	buffer_timer -= _delta
	return next_state

func physics_process(_delta: float) -> PlayerState:
	if player.is_on_floor() && buffer_timer <= 0:
		return ground
	return super(_delta)
		
func handle_input(_event : InputEvent) -> PlayerState:
	if _event.is_action_pressed("attack"):
		return attack
	return next_state
