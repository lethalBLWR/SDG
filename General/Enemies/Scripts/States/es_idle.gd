class_name ESIdle extends EnemyState
# Stands still and plays an animation for a while, like a lizard rummaging for parts.
# The decision engine switches between this and ESWalk until it sees the player


#region / export variables
# How long it walks around before doing this again
@export_range(0.5, 20.0, 0.1, "suffix:s") var time_between : float = 3.0

# How long it stays here
@export_range(0.5, 20.0, 0.1, "suffix:s") var duration : float = 2.0
#endregion


func enter() -> void:
	enemy.play_animation(animation_name if animation_name else "idle")


func physics_update(_delta : float) -> void:
	enemy.velocity.x = 0
