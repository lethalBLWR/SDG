@tool
@icon("res://Assets/icons/out_of_bounds.svg")
class_name OutOfBounds extends Area2D
# Sends the player back to the last safe ground they stood on when they touch
# it. Use it for pits, fire, spikes and so on

enum DamageType {
	NONE,   # only respawns
	LIGHT,  # respawns and takes light_damage
	HEAVY,  # respawns and takes heavy_damage
}

@export var damage_type : DamageType = DamageType.NONE
@export_range(0.0, 100.0, 0.5, "or_greater", "suffix:hp") var light_damage : float = 3.0
@export_range(0.0, 100.0, 0.5, "or_greater", "suffix:hp") var heavy_damage : float = 10.0

# The node's origin is the middle of the box
@export var size : Vector2 = Vector2(256, 64) :
	set(value):
		size = value.max(Vector2(4, 4))
		_update_size()

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	_update_size()
	if(Engine.is_editor_hint()):
		return
	body_entered.connect(_on_body_entered)


func get_damage() -> float:
	match damage_type:
		DamageType.LIGHT:
			return light_damage
		DamageType.HEAVY:
			return heavy_damage
	return 0.0


func _on_body_entered(body : Node2D) -> void:
	if(body is Player):
		body.respawn_tracker.respawn(get_damage())


func _update_size() -> void:
	# The setter can run while the scene is still loading, before the child exists
	if(!is_node_ready()):
		return
	# A new shape each time, so two areas never share one
	var rect : RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	collision_shape.shape = rect
