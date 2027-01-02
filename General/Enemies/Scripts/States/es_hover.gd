class_name ESHover extends EnemyState
# Flies. With a target it flaps in the air above the player and gets close enough for the
# next swoop. Without one it flies above a sound it heard, or back home


#region / constant variables
# Starts to slow down when it gets close to the spot. Higher = stops later and harder
const ARRIVE_STRENGTH : float = 4.0

# This close to its flying height or swoop distance counts as being there
const TOLERANCE : float = 30.0

# Swoops anyway after this long, or something in the way could keep it up there forever
const MAX_WAIT : float = 8.0

# Ignores tiny differences, or it would keep turning when it is right above the player
const TURN_DISTANCE : float = 10.0
#endregion


#region / export variables
@export_range(0.0, 10.0, 0.1, "suffix:s") var time_between_swoops : float = 0.8

@export_group("Flying")
@export var fly_speed : float = 220.0

# How quickly it speeds up, slows down and turns. Lower = floatier
@export var acceleration : float = 900.0

# How far above the player's feet it flies. Under a low ceiling it stays below that
@export_range(0.0, 1000.0, 10.0, "suffix:px") var fly_height : float = 260.0

# It swoops from between these two distances, left or right of the player
@export_range(0.0, 1000.0, 10.0, "suffix:px") var min_swoop_distance : float = 140.0
@export_range(0.0, 1000.0, 10.0, "suffix:px") var max_swoop_distance : float = 300.0

@export_group("Flapping")
# How far it bobs up and down, and how many times per second
@export_range(0.0, 100.0, 1.0, "suffix:px") var bob_height : float = 12.0
@export_range(0.0, 5.0, 0.1) var bob_speed : float = 1.2
#endregion


#region / standard variables
var timer : float = 0.0

# Set by the decision engine
var home : Vector2

# The highest it can fly. -INF = no ceiling
var highest_y : float = -INF

# The side of the player it flies on: -1 = left, 1 = right
var side : float = 1.0
#endregion


func enter() -> void:
	timer = 0.0
	play_state_animation("fly")

	# It always faces the way it just flew, so if it is right above the player, it uses that
	side = blackboard.dir
	if(blackboard.target):
		var distance_x : float = enemy.global_position.x - blackboard.target.global_position.x
		if(absf(distance_x) > TURN_DISTANCE):
			side = signf(distance_x)


func exit() -> void:
	# Only sideways speed is kept, or it would drift up or down while it is stunned
	enemy.velocity.y = 0


func physics_update(delta : float) -> void:
	timer += delta

	var spot : Vector2 = home
	if(blackboard.target):
		spot = get_fight_spot()
		face(blackboard.target.global_position.x)
	elif(blackboard.is_searching):
		# Stays up high, and only flies above the sound
		spot.x = blackboard.sound_position.x
		face(spot.x)
	else:
		face(home.x)

	var way : Vector2 = spot - enemy.global_position
	var wanted : Vector2 = (way * ARRIVE_STRENGTH).limit_length(fly_speed)
	enemy.velocity = enemy.velocity.move_toward(wanted, acceleration * delta)


# In the air above the player, far enough to the side for a good swoop
func get_fight_spot() -> Vector2:
	# No room on this side, so use the other one
	if(enemy.is_on_wall() && enemy.get_wall_normal().x != 0):
		side = signf(enemy.get_wall_normal().x)

	var spot : Vector2 = Vector2(enemy.global_position.x, get_fly_y())
	spot.y += sin(timer * TAU * bob_speed) * bob_height

	# Straight up first, so it never skims over the ground
	if(!is_high()):
		return spot

	var player_x : float = blackboard.target.global_position.x
	var distance : float = (enemy.global_position.x - player_x) * side
	spot.x = player_x + clampf(distance, min_swoop_distance, max_swoop_distance) * side
	return spot


func get_fly_y() -> float:
	return maxf(blackboard.target.global_position.y - fly_height, highest_y)


func is_high() -> bool:
	return enemy.global_position.y <= get_fly_y() + TOLERANCE


func face(x : float) -> void:
	var distance_x : float = x - enemy.global_position.x
	if(absf(distance_x) > TURN_DISTANCE && signf(distance_x) != blackboard.dir):
		enemy.change_dir(signf(distance_x))


# Only swoops from up in the air and near the player
func is_ready() -> bool:
	if(timer < time_between_swoops):
		return false

	if(timer >= MAX_WAIT):
		return true

	var distance : float = absf(blackboard.target.global_position.x - enemy.global_position.x)
	if(distance < min_swoop_distance - TOLERANCE || distance > max_swoop_distance + TOLERANCE):
		return false

	return is_high()
