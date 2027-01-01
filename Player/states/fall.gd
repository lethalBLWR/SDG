class_name PlayerStateFall extends PlayerState


#region / export variables
@export var fall_gravity_multiplier : float = 1.165
@export var coyote_time : float = 0.125
@export var jump_buffer_time : float = 0.125
@export var peak_fall_speed : float = 0.0
@export_range(0.5, 0.99, 0.01) var post_fall_threshold : float = 0.9
#endregion


#region / standard variables
var coyote_timer : float = 0
var buffer_timer : float = 0
#endregion


#region / on-ready variables
const LAND_AUDIO = preload("res://Assets/audio/player/land.wav")
#endregion


#what happens when the state is initialized?
func init() -> void:
	pass


#what happens when we enter this state?
func enter() -> void:
	#Play animation
	# Making sure that the fall speed isn't set to any value
	peak_fall_speed = 0.0

	# Reset the buffer here instead of in exit(), so PostFall can carry it over
	buffer_timer = 0

	player.animation_player.play( "Jump" )
	player.animation_player.pause()
	player.gravity_multiplier = fall_gravity_multiplier

	# No coyote time after a jump, an air attack or a hit, otherwise the player could jump in mid-air
	if(player.jump_count == 0):
		player.jump_count = 1

	var prev : PlayerState = player.previous_state
	if(prev == jump || prev == attack || prev == dash || prev == rewind || prev == take_damage):
		coyote_timer = 0
	else:
		coyote_timer = coyote_time

	pass


#what happens when we exit this state?
func exit() -> void:
	player.gravity_multiplier = 1.0
	# Printing the fall speed of Silas, in order to determine how the range of where the animation
	# should be playing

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
		if(coyote_timer > 0):
			player.jump_count = 0
			return jump
		elif(player.jump_count <= 1 && player.double_jump):
			return jump
		else:
			buffer_timer = jump_buffer_time

	# Same short hop rule as jump.gd, for when a swing or rewind ended on the way up
	if(_event.is_action_released("jump") && player.velocity.y < 0):
		player.velocity.y *= 0.5

	return next_state


#what happens each process tick of this state?
func process(_delta: float) -> PlayerState:
	coyote_timer -= _delta
	buffer_timer -= _delta

	set_jump_frame()

	return next_state


#what happens each physics_process tick of this state?
func physics_process(_delta: float) -> PlayerState:
	if(player.is_on_floor()):
		VisualEffects.land_dust(player.global_position)
		Audio.play_spatial_sound(LAND_AUDIO, player.global_position, false, true, 0.5)

		if(buffer_timer > 0):
			return jump

		return idle

	# Checked before velocity.x changes, right after the player touched the wall
	if(wall_jump.can_enter()):
		return wall_jump

	# Same as in jump.gd, for when the jump ended before the push did
	player.velocity.x = wall_jump.get_air_speed(player.direction.x * player.move_speed)

	# This checks a range between the peak_fall_speed and the player's velocity and returns
	# whichever of the two is higher
	peak_fall_speed = maxf(peak_fall_speed, player.velocity.y)

	if(player.velocity.y >= player.max_fall_velocity * post_fall_threshold):
		return post_fall

	return next_state


func set_jump_frame() -> void:
	var frame : float = remap(player.velocity.y, 0.0, player.max_fall_velocity, 1.0, 2.0)

	player.animation_player.seek(frame, true)
	pass
