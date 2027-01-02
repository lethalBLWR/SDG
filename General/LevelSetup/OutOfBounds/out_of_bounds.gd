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


#region / constant variables
# Enemies stand on the floor of a pit, so their feet end up this far below the box
const ENEMY_MARGIN : float = 80.0
#endregion


#region / export variables
@export var damage_type : DamageType = DamageType.NONE
@export_range(0.0, 100.0, 0.5, "or_greater", "suffix:hp") var light_damage : float = 3.0
@export_range(0.0, 100.0, 0.5, "or_greater", "suffix:hp") var heavy_damage : float = 10.0

# The node's origin is the middle of the box
@export var size : Vector2 = Vector2(256, 64) :
	set(value):
		size = value.max(Vector2(4, 4))
		_update_size()
#endregion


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


# True if an enemy was knocked into this, where the player can't reach it. Used by the rooms
# that only open once every enemy is defeated (enemy_group.gd and enemy_rush.gd)
func has_caught(enemy : Enemy) -> bool:
	var box : Rect2 = Rect2(global_position - size / 2.0, size)
	return box.grow_side(SIDE_BOTTOM, ENEMY_MARGIN).has_point(enemy.global_position)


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
