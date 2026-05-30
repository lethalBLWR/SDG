class_name PlayerStateCrouch extends PlayerState

@export var deceleration_rate : float = 10
#what happens when the state is initialized?
func init() -> void:
	pass
	
#what happens when we enter this state?
func enter() -> void:
	#Play animation
	player.collision_stand.disabled = true
	player.collision_crouch.disabled = false
	player.sprite.scale.y = 0.743
	player.sprite.position.y = -54.5
	
#what happens when we exit this state?
func exit() -> void:
	player.collision_stand.disabled = false
	player.collision_crouch.disabled = true
	player.sprite.scale.y = 1
	player.sprite.position.y = -72

	
	
#what happens when an input is pressed?
func handle_input(_event: InputEvent) -> PlayerState:
	if _event.is_action_pressed("jump"):
		if player.one_way_platform_ray_cast.is_colliding() == true:
			player.position.y += 4
			return fall
		return jump
	return next_state
	
#what happens each process tick of this state?
func process(_delta: float) -> PlayerState:
	if player.direction.y <= 0.5:
		return idle
	return next_state
	
#what happens each physics_process tick of this state?
func physics_process(_delta: float) -> PlayerState:
	player.velocity.x -= player.velocity.x * deceleration_rate * _delta
	if player.is_on_floor() == false:
		return fall
	return next_state
	
