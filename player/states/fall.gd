class_name PlayerStateFall extends PlayerState

@export var fall_gravity_multiplier : float = 1.165
@export var coyote_time : float = 0.125
@export var jump_buffer_time : float = 0.125

var coyote_timer : float = 0
var buffer_timer : float = 0

#what happens when the state is initialized?
func init() -> void:
	
	pass
	
#what happens when we enter this state?
func enter() -> void:
	#Play animation
	player.animation_player.play( "Jump" )
	player.animation_player.pause()
	player.gravity_multiplier = fall_gravity_multiplier
	if player.previous_state == jump:
		coyote_timer = 0
	else:
		coyote_timer = coyote_time
	pass
	
#what happens when we exit this state?
func exit() -> void:
	player.collision_stand.disabled = false
	player.collision_crouch.disabled = true
	player.gravity_multiplier = 1.0
	
	pass


func _player_can_fall_through_one_way_platform() -> bool:
	if player.is_on_floor() == false: 
		return false
	if player.animation_player.is_playing():
		return false
	player.one_way_platform_shape_cast.force_shapecast_update()
	return player.one_way_platform_shape_cast.is_colliding()
	

#what happens when an input is pressed?
func handle_input(_event : InputEvent) -> PlayerState:
	if _event.is_action_pressed("jump"):
		if coyote_timer > 0:
			return jump 
		else:
			buffer_timer = jump_buffer_time
	return next_state
	
#what happens each process tick of this state?
func process(_delta: float) -> PlayerState:
	coyote_timer -= _delta
	buffer_timer -= _delta
	set_jump_frame()
	if _player_can_fall_through_one_way_platform():
		player.position.y += 4
	return next_state
	
#what happens each physics_process tick of this state?
func physics_process(_delta: float) -> PlayerState:
	if player.is_on_floor():
		if buffer_timer > 0:
			return jump
		return idle
	player.velocity.x = player.direction.x * player.move_speed
	return next_state
	
	
func set_jump_frame() -> void:
	var frame : float = remap(player.velocity.y,0.0, player.max_fall_velocity, 1.0, 2.0)
	player.animation_player.seek(frame, true)
	pass
