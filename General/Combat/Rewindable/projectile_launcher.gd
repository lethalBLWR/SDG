class_name ProjectileLauncher extends Node2D
# Fires a projectile every few seconds. Made for testing the rewind, but it
# works for traps and puzzles too


#region / export variables
@export var projectile_scene : PackedScene
@export var direction : Vector2 = Vector2.LEFT
@export_range(0.2, 10.0, 0.1, "suffix:s") var fire_delay : float = 2.0

# What happens when the player reflects the shots
@export var reflect : RewindableProjectile.Reflect = RewindableProjectile.Reflect.STRAIGHT
#endregion


#region / standard variables
var timer : float = 0.0
#endregion


func _physics_process(delta: float) -> void:
	timer += delta
	if(timer >= fire_delay):
		timer = 0
		fire()


func fire() -> void:
	var projectile : RewindableProjectile = projectile_scene.instantiate()

	# A sibling and not a child, so moving the launcher doesn't move its shots
	add_sibling(projectile)

	projectile.global_position = global_position
	projectile.reset_physics_interpolation()
	projectile.shooter = self
	projectile.reflect = reflect
	projectile.launch(direction)
