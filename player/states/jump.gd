class_name PlayerStateJump extends PlayerState


#region / on-ready variables
@onready var jump_audio: AudioStreamPlayer2D = %JumpAudio
#endregion


#what happens when the state is initialized?
func init() -> void:
	pass


#what happens when we enter this state?
func enter() -> void:
	if(player.is_on_floor()):
		# Buffered jumps skip Idle, so the count has to be reset here too
		player.jump_count = 0
		player.dash_count = 0
		VisualEffects.hit_dust(player.global_position)

	VisualEffects.jump_dust(player.global_position)
	player.animation_player.play( "Jump" )
	player.animation_player.pause()

	#player.velocity.y = -player.jump_velocity * 1.1
	#jump_audio.play()
	do_jump()

	# Buffered jump (pressed while falling) but the button was already
	# released: short hop, same as letting go of jump early
	if(player.previous_state is PlayerStateFall && !Input.is_action_pressed("jump")):
		player.velocity.y *= 0.5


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

	# Double jump while still rising. Calls do_jump() directly because
	# change_state() ignores a switch to the state we're already in
	if(_event.is_action_pressed("jump") && player.double_jump && player.jump_count <= 1):
		VisualEffects.jump_dust(player.global_position)
		do_jump()

	# A new left/right press during a wall jump's push gives the steering back.
	# Only a new press counts, because the player is often still holding towards
	# the wall when they jump, and that would cancel every push
	if(_event.is_action_pressed("left") || _event.is_action_pressed("right")):
		wall_jump.cancel_push()

	# Letting go of jump while still rising cuts the jump short.
	# The longer the button is held, the higher the jump
	if(_event.is_action_released("jump")):
		player.velocity.y *= 0.5

	return next_state


#what happens each process tick of this state?
func process(_delta: float) -> PlayerState:
	set_jump_frame()
	return next_state


#what happens each physics_process tick of this state?
func physics_process(_delta: float) -> PlayerState:
	if(player.is_on_floor()):
		return idle
	elif(player.velocity.y >= 0):
		return fall

	# Just jumped off a wall: push away from it instead of following the input,
	# otherwise holding towards the wall would cancel the jump
	if(wall_jump.is_pushing()):
		player.velocity.x = wall_jump.jump_dir * wall_jump.push_speed
		player.face(wall_jump.jump_dir)
		return next_state

	player.velocity.x = player.direction.x * player.move_speed
	return next_state


func set_jump_frame() -> void:
	# The "Jump" animation is 0-1 seconds for rising and 1-2 for falling (see fall.gd),
	# so map takeoff speed -> 0.0 and the peak of the jump (velocity 0) -> 1.0
	var takeoff_velocity : float = -player.jump_velocity * 1.1
	var frame : float = remap(player.velocity.y, takeoff_velocity, 0.0, 0.0, 1.0)
	frame = clampf(frame, 0.0, 1.0)

	player.animation_player.seek(frame, true)

	pass


func do_jump() -> void:
	if(player.jump_count > 0):
		if(player.double_jump == false):
			return
		elif(player.jump_count > 1):
			return

	player.jump_count += 1
	player.velocity.y = -player.jump_velocity * 1.1

	jump_audio.play()
