class_name ESSwoop extends EnemyState
# Swoops down through the spot where the player is, and back up on the other side.
# The path is an arc: it starts and ends at the same height, with the player at the bottom.
# It has no AttackArea, touching the enemy (its HazardArea) is what hurts


#region / constant variables
# The player's position is at their feet, so aim this much higher
const PLAYER_CENTER : Vector2 = Vector2(0, -59)
#endregion


#region / export variables
@export var swoop_speed : float = 420.0

# How far one swoop goes at least and at most, left or right
@export_range(0.0, 3000.0, 10.0, "suffix:px") var min_width : float = 260.0
@export_range(0.0, 3000.0, 10.0, "suffix:px") var max_width : float = 800.0

# The shortest a swoop can take, so the player always has time to react
@export_range(0.1, 5.0, 0.05, "suffix:s") var min_duration : float = 0.9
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
	duration = maxf(width / swoop_speed, min_duration)
	enemy.velocity.x = width / duration * blackboard.dir

	# Stretch the animation, so it points down on the way down, and up on the way up
	var anim : String = animation_name if animation_name else "attack"
	enemy.animation.stop()
	enemy.animation.play(anim, -1, enemy.animation.get_animation(anim).length / duration)


func exit() -> void:
	enemy.velocity = Vector2.ZERO
	blackboard.can_decide = true


func physics_update(delta : float) -> void:
	timer += delta

	# 0 at the start, 1 at the bottom, 0 at the end
	var part : float = minf(timer / duration, 1.0)
	var height : float = 4.0 * part * (1.0 - part)

	enemy.velocity.y = (start_y + depth * height - enemy.global_position.y) / delta

	if(timer >= duration):
		blackboard.can_decide = true
