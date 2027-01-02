class_name ESSwoop extends EnemyState
# Swoops down through the spot where the player is, and back up on the other side.
# The path is an arc: it starts and ends at the same height, with the player at the bottom.
# It has no AttackArea, touching the enemy (its HazardArea) is what hurts


#region / constant variables
# The player's position is at their feet, so aim this much higher
const PLAYER_CENTER : Vector2 = Vector2(0, -59)

# Touching something in the first moment doesn't count as flying into it
const START_TIME : float = 0.15
#endregion


#region / export variables
# The average speed along the whole arc, so a deeper swoop takes longer
@export var swoop_speed : float = 420.0

# How far one swoop goes at least and at most, left or right
@export_range(0.0, 3000.0, 10.0, "suffix:px") var min_width : float = 260.0
@export_range(0.0, 3000.0, 10.0, "suffix:px") var max_width : float = 800.0

# The shortest a swoop can take, so the player always has time to react
@export_range(0.1, 5.0, 0.05, "suffix:s") var min_duration : float = 1.2
#endregion


#region / standard variables
var timer : float = 0.0
var duration : float = 1.0
var start_y : float = 0.0
var depth : float = 0.0
#endregion


func enter() -> void:
	blackboard.can_decide = false
	timer = 0.0
	start_y = enemy.global_position.y

	# The aim is locked here, so moving away dodges it
	var way : Vector2 = Vector2.ZERO
	if(blackboard.target):
		way = blackboard.target.global_position + PLAYER_CENTER - enemy.global_position

	if(way.x * blackboard.dir < 0):
		enemy.change_dir(signf(way.x))

	# The player is in the middle of the arc, so it's twice as wide
	var width : float = clampf(absf(way.x) * 2.0, min_width, max_width)
	depth = maxf(way.y, 0.0)

	# Roughly how long the arc is: down one side and up the other
	var path_length : float = Vector2(width, depth * 2.0).length()
	duration = maxf(path_length / swoop_speed, min_duration)
	enemy.velocity.x = width / duration * blackboard.dir

	# Stretch the animation, so it points down on the way down, and up on the way up
	var anim : String = get_animation("attack")
	enemy.animation.stop()
	enemy.animation.play(anim, -1, enemy.animation.get_animation(anim).length / duration)


# Keeps the sideways speed, so it glides out of the swoop instead of stopping in the air
func exit() -> void:
	enemy.velocity.y = 0
	blackboard.can_decide = true


func physics_update(delta : float) -> void:
	timer += delta

	# 0 at the start, 1 at the bottom, 0 at the end. The curve is flat at the start, the
	# bottom and the end, so it dives and pulls up smoothly
	var part : float = minf(timer / duration, 1.0)
	var height : float = (1.0 - cos(part * TAU)) / 2.0

	enemy.velocity.y = (start_y + depth * height - enemy.global_position.y) / delta

	# Flew into a wall or the floor. End the swoop, or it would scrape along it.
	# A flying enemy has no floor, so everything it touches counts as a wall
	var is_blocked : bool = timer > START_TIME && enemy.is_on_wall()
	if(timer >= duration || is_blocked):
		blackboard.can_decide = true
