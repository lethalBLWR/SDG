class_name ESHover extends EnemyState
# Flies in place between two swoops, and goes back up to the height it hangs at.
# Without a target it flies above a sound it heard, or home


#region / export variables
@export_range(0.0, 10.0, 0.1, "suffix:s") var time_between_swoops : float = 0.5
@export var fly_speed : float = 200.0
#endregion


#region / standard variables
var timer : float = 0.0

# Set by the decision engine
var home : Vector2
#endregion


func enter() -> void:
	timer = 0.0
	enemy.play_animation(animation_name if animation_name else "fly")


func exit() -> void:
	enemy.velocity = Vector2.ZERO


func physics_update(delta : float) -> void:
	timer += delta

	var spot : Vector2 = home
	if(blackboard.target):
		spot.x = enemy.global_position.x
		face(blackboard.target.global_position.x)
	elif(blackboard.is_searching):
		# Stays up high, and only flies above the sound
		spot.x = blackboard.sound_position.x
		face(spot.x)
	else:
		face(home.x)

	# Never further than the spot in one frame, so it doesn't shake around it
	var way : Vector2 = spot - enemy.global_position
	enemy.velocity = way.limit_length(fly_speed * delta) / delta


func face(x : float) -> void:
	var new_dir : float = signf(x - enemy.global_position.x)
	if(new_dir != 0 && new_dir != blackboard.dir):
		enemy.change_dir(new_dir)


func is_ready() -> bool:
	return timer >= time_between_swoops


func is_home() -> bool:
	return enemy.global_position.distance_to(home) < 4.0
