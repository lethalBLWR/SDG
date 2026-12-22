@icon("res://Assets/icons/hazard_area.svg")

class_name HazardArea extends AttackArea


func _ready() -> void:
	super()
	visible = true
	monitoring = true
	# Layer 9 (Hazard) lets the respawn system stay away from this area
	set_collision_layer_value(9, true)
	
	
	pass
