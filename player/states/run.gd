class_name PlayerStateRun extends PlayerState
@export var deceleration_rate : float = 10



#what happens when the state is initialized?
func init() -> void:
	pass
	
#what happens when we enter this state?
func enter() -> void:
	# Play animation
	player.animation_player.play( "Run" )

	pass
	
#what happens when we exit this state?
func exit() -> void:
	pass
	
#what happens when an input is pressed?
func handle_input(_event : InputEvent) -> PlayerState:
	if _event.is_action_pressed("jump"):
		return jump
	return next_state
	
#what happens each process tick of this state?
func process(_delta: float) -> PlayerState:
	if player.direction.x == 0:
		return idle
	elif player.direction.y > 0.5:
		return crouch
	return next_state

func _player_can_fall_through_one_way_platform() -> bool:
	if player.is_on_floor() == false: 
		return false
	if player.animation_player.is_playing():
		return false
	player.one_way_platform_shape_cast.force_shapecast_update()
	return player.one_way_platform_shape_cast.is_colliding()
	
	
#what happens each physics_process tick of this state?
func physics_process(_delta: float) -> PlayerState:
	player.velocity.x = player.direction.x * player.move_speed
	if _player_can_fall_through_one_way_platform():
		player.position.y += 4
	if player.is_on_floor() == false:
		return fall
	return next_state

	
