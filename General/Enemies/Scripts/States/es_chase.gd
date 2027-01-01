class_name ESChase extends EnemyState
# Walks towards the player, or to a sound it heard. Waits at edges and walls instead of
# falling off


#region / export variables
@export var chase_speed : float = 90.0

# Stops this close to the player, and only turns to face them
@export_range(0.0, 1000.0, 1.0, "suffix:px") var stop_distance : float = 60.0

# Runs away when the player is closer than this. 0 = never runs away
@export_range(0.0, 1000.0, 1.0, "suffix:px") var flee_distance : float = 0.0
#endregion


#region / constant variables
# Ignores tiny differences, or it would keep turning when the player is right above it
const TURN_DISTANCE : float = 10.0
#endregion


func enter() -> void:
	enemy.play_animation(animation_name if animation_name else "chase")


func physics_update(_delta : float) -> void:
	var dir : float = sin(blackboard.target.global_position.x - enemy.global_position.x)
	enemy.velocity.x = dir * chase_speed
	if(!blackboard.target):
		if(blackboard.is_searching):
			go_to_sound()
		else:
			stand()
		return

	var distance_x : float = blackboard.target.global_position.x - enemy.global_position.x
	var to_player : float = signf(distance_x) if absf(distance_x) > TURN_DISTANCE else blackboard.dir

	if(absf(distance_x) < flee_distance):
		face(-to_player)
		if(!enemy.should_turn_around()):
			move()
			return

		# Cornered, so face the player instead
		face(to_player)
		stand()
		return

	face(to_player)
	if(absf(distance_x) <= stop_distance || enemy.should_turn_around()):
		stand()
	else:
		move()


# PlayerSensor ends the search once it has stood still for long enough
func go_to_sound() -> void:
	var distance_x : float = blackboard.sound_position.x - enemy.global_position.x
	if(absf(distance_x) <= TURN_DISTANCE):
		stand()
		return

	face(signf(distance_x))
	if(enemy.should_turn_around()):
		stand()
	else:
		move()


func face(new_dir : float) -> void:
	if(new_dir != blackboard.dir):
		enemy.change_dir(new_dir)


func move() -> void:
	enemy.velocity.x = chase_speed * blackboard.dir
	enemy.play_animation(animation_name if animation_name else "walk")


# Freezes the walk animation, so its feet don't move while it stands
func stand() -> void:
	enemy.velocity.x = 0
	enemy.animation.pause()
