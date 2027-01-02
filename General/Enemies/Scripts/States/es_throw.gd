class_name ESThrow extends ESAttack
# An attack that throws a Projectile (see projectile.gd) at the player, like a fireball.
# ESShoot does the same for shots that the player can reflect.
# Speed, gravity and damage are set in the projectile's own scene


#region / constant variables
# The player's position is at their feet, so aim this much higher
const PLAYER_CENTER : Vector2 = Vector2(0, -59)

# Where it throws if the player isn't in front anymore, when the enemy faces right
const FORWARD_TARGET : Vector2 = Vector2(300, 0)
#endregion


#region / export variables
@export_group("Throw")
@export var projectile_scene : PackedScene

# Where it comes from, when the enemy faces right
@export var muzzle : Vector2 = Vector2(30, -50)

# When it leaves the hand. Match this to the animation
@export_range(0.0, 10.0, 0.01, "suffix:s") var throw_time : float = 0.5
#endregion


#region / standard variables
var has_thrown : bool = false
#endregion


func enter() -> void:
	super()
	has_thrown = false


func physics_update(delta : float) -> void:
	super(delta)

	if(!has_thrown && timer >= throw_time):
		has_thrown = true
		throw()


func throw() -> void:
	var projectile : Projectile = projectile_scene.instantiate()
	var start : Vector2 = enemy.global_position + Vector2(get_reach() * blackboard.dir, muzzle.y)

	# A sibling and not a child, so it doesn't move with the enemy, and stays when it dies
	enemy.add_sibling(projectile)

	# After the line above, because start() aims from where the projectile is in the level
	projectile.global_position = start
	projectile.start(get_target(start))


# How far in front of the enemy the player is. Negative = behind it
func get_distance_ahead() -> float:
	return (blackboard.target.global_position.x - enemy.global_position.x) * blackboard.dir


# A player right next to the enemy is closer than its hand, so don't throw from behind them
func get_reach() -> float:
	if(!blackboard.target || get_distance_ahead() < 0):
		return muzzle.x

	return minf(muzzle.x, get_distance_ahead())


func get_target(start : Vector2) -> Vector2:
	# Never backwards, if the player got behind it during the wind-up
	if(!blackboard.target || get_distance_ahead() < 0):
		return start + FORWARD_TARGET * Vector2(blackboard.dir, 1)

	return blackboard.target.global_position + PLAYER_CENTER
