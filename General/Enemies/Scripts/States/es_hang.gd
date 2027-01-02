class_name ESHang extends EnemyState
# Hangs from the ceiling until the player gets close. The first time, it moves itself up
# to the ceiling, so it can be placed anywhere below one


#region / export variables
# How far up it looks for a ceiling
@export_range(0.0, 2000.0, 10.0, "suffix:px") var max_ceiling_distance : float = 600.0

# From the ceiling down to the middle of the enemy
@export_range(0.0, 200.0, 1.0, "suffix:px") var hang_length : float = 36.0
#endregion


#region / standard variables
# Where it hangs. The other flying states use this too
var home : Vector2
var found_home : bool = false

# False if there was no ceiling above it. Then its home is just where it started
var has_ceiling : bool = false
#endregion


func enter() -> void:
	enemy.velocity = Vector2.ZERO
	play_state_animation("hang")


func physics_update(_delta : float) -> void:
	enemy.velocity = Vector2.ZERO
	if(!found_home):
		return

	# The first time it can be far below the ceiling, so don't draw it flying up there
	var is_far_away : bool = !is_at_home()
	enemy.global_position = home
	if(is_far_away):
		enemy.reset_physics_interpolation()


# The decision engine calls this before the first decision, so the home is always known,
# even if the enemy starts out fighting and never hangs (like in an EnemyRush).
# Not in enter(), because the level's collisions don't exist yet when it starts
func find_home() -> void:
	found_home = true
	home = enemy.global_position

	var from : Vector2 = enemy.global_position
	var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2.UP * max_ceiling_distance, 1)
	var hit : Dictionary = enemy.get_world_2d().direct_space_state.intersect_ray(ray)
	if(hit):
		has_ceiling = true
		home.y = hit.position.y + hang_length


func is_at_home() -> bool:
	return enemy.global_position.distance_to(home) < 4.0
