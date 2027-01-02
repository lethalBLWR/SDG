class_name ESShoot extends ESAttack
# An attack that also fires projectiles. Used for thrown bones, flying parts and steam


#region / export variables
@export_group("Shots")
@export var projectile_scene : PackedScene
@export var damage : float = 3.0

# What happens when the player reflects the shots. Off = they can't be reflected
@export var reflect : RewindableProjectile.Reflect = RewindableProjectile.Reflect.STRAIGHT

# Where shots come from, when the enemy faces right
@export var muzzle : Vector2 = Vector2(40, -70)

@export_range(1, 30) var shot_count : int = 1
@export_range(0.0, 10.0, 0.01, "suffix:s") var first_shot : float = 0.4

# 0 = all of them at once
@export_range(0.0, 5.0, 0.01, "suffix:s") var time_between_shots : float = 0.0

# On = fires at the player. Off = uses Angle
@export var aim_at_player : bool = true

# 0 = forward, 90 = straight up
@export_range(-180.0, 180.0, 1.0, "suffix:°") var angle : float = 0.0

# All the shots together are spread over this angle
@export_range(0.0, 360.0, 1.0, "suffix:°") var spread : float = 0.0
#endregion


#region / constant variables
# The player's position is at their feet, so aim this much higher
const PLAYER_CENTER : Vector2 = Vector2(0, -59)
#endregion


#region / standard variables
var shots_fired : int = 0
#endregion


func enter() -> void:
	super()
	shots_fired = 0


func physics_update(delta : float) -> void:
	super(delta)

	while(shots_fired < shot_count && timer >= first_shot + time_between_shots * shots_fired):
		fire()
		shots_fired += 1


func fire() -> void:
	var projectile : RewindableProjectile = projectile_scene.instantiate()

	# A sibling and not a child, so shots don't move with the enemy, and stay when it dies
	enemy.add_sibling(projectile)
	projectile.global_position = enemy.global_position + Vector2(get_reach() * blackboard.dir, muzzle.y)

	projectile.attack_area.damage = damage
	projectile.shooter = enemy
	projectile.reflect = reflect
	projectile.launch(get_direction(projectile.global_position))


# A player right next to the enemy is closer than its muzzle, so don't shoot from behind them
func get_reach() -> float:
	if(!blackboard.target):
		return muzzle.x

	var ahead : float = (blackboard.target.global_position.x - enemy.global_position.x) * blackboard.dir
	if(ahead < 0):
		return muzzle.x

	return minf(muzzle.x, ahead)


func get_direction(from : Vector2) -> Vector2:
	var direction : Vector2 = Vector2.from_angle(deg_to_rad(-angle))
	direction.x *= blackboard.dir

	if(aim_at_player && blackboard.target):
		direction = from.direction_to(blackboard.target.global_position + PLAYER_CENTER)

		# Never backwards, if the player jumped over it during the wind-up
		if(direction.x * blackboard.dir < 0):
			direction = Vector2(blackboard.dir, 0)

	if(shot_count == 1):
		return direction

	# 0 for the first shot, 1 for the last one
	var part : float = float(shots_fired) / (shot_count - 1)
	return direction.rotated(deg_to_rad(spread) * (part - 0.5))
