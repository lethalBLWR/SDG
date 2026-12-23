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


func _ready() -> void:
	# Set here so it works both as a scene and when added with the + button
	collision_layer = 256   # Hazard
	collision_mask = 16     # Player
	_update_size()
	if(Engine.is_editor_hint()):
		# Fit a collision shape that gets added by hand later
		child_entered_tree.connect(_on_child_entered)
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
	var has_shape : bool = false
	for c in get_children():
		if(c is CollisionShape2D):
			has_shape = true
			_fit(c)
	if(!has_shape):
		var shape_node : CollisionShape2D = CollisionShape2D.new()
		_fit(shape_node)
		add_child(shape_node)
	queue_redraw()


# Makes the shape exactly as big as the red box
func _fit(shape_node : CollisionShape2D) -> void:
	# A new shape each time, so two areas never share one
	var rect : RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	shape_node.shape = rect
	shape_node.transform = Transform2D.IDENTITY
	# Red instead of Godot's usual teal
	shape_node.debug_color = Color(1, 0.1, 0.2, 0.45)


func _on_child_entered(node : Node) -> void:
	if(node is CollisionShape2D):
		_update_size.call_deferred()


# Outline and size label in the editor. Players never see them
func _draw() -> void:
	if(!Engine.is_editor_hint()):
		return
	var box : Rect2 = Rect2(-size / 2, size)
	draw_rect(box, Color(1, 0.2, 0.3), false, 3)
	var text : String = "%d x %d" % [roundi(size.x), roundi(size.y)]
	draw_string(ThemeDB.fallback_font, box.position + Vector2(0, -6), text)
