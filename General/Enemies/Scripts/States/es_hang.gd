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
var found_ceiling : bool = false
#endregion


func enter() -> void:
	enemy.velocity = Vector2.ZERO
	enemy.play_animation(animation_name if animation_name else "hang")


func physics_update(_delta : float) -> void:
	enemy.velocity = Vector2.ZERO
	if(!found_ceiling):
		find_ceiling()


# Not in enter(), because the level's collisions don't exist yet when it starts
func find_ceiling() -> void:
	found_ceiling = true

	var from : Vector2 = enemy.global_position
	var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2.UP * max_ceiling_distance, 1)
	var hit : Dictionary = enemy.get_world_2d().direct_space_state.intersect_ray(ray)
	if(hit):
		enemy.global_position.y = hit.position.y + hang_length

	home = enemy.global_position
