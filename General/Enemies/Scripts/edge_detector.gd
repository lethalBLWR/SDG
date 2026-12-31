class_name EdgeDetector extends RayCast2D

signal edge_detected


var colliding : bool = true
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	
	set_collision_mask_value(1,true)
	set_collision_mask_value(2, true)
	pass # Replace with function body.
	

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _physics_process(delta: float) -> void:
	var _is_colliding : bool = is_colliding()
	if(colliding != _is_colliding):
		colliding = _is_colliding
		if(!colliding):
			edge_detected.emit()
			
			
func direction_changed(new_dir) -> void: 
	
	if(new_dir < 0 && position.x > 0 || new_dir > 0 && position.x < 0):
		position.x += -1
		pass
	
