class_name EdgeDetector extends RayCast2D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	
	set_collision_mask_value(1,true)
	set_collision_mask_value(2, true)
	pass # Replace with function body.
	

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


# True when there is no ground in front of the enemy
func is_at_edge() -> bool:
	return !is_colliding()


func direction_changed(new_dir : float) -> void:
	# Move to the other side, so it always looks at the ground in front of the enemy
	if(new_dir < 0 && position.x > 0 || new_dir > 0 && position.x < 0):
		position.x *= -1

		# Check the new side right away, or the enemy would turn around again next frame
		force_raycast_update()
	
