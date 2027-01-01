@tool
@icon("res://Assets/icons/level_bounds.svg")

class_name CameraZone extends Area2D
# Changes the camera while the player is inside the blue box. Every zone has its own
# settings, and everything goes back to normal when the player leaves.
# The dashed pink box shows how far the camera can see while this zone is used


#region / constant variables
const ZONE_COLOR : Color = Color(0.25, 0.65, 1.0)

# Pink and dashed, so it can't be mixed up with the yellow box of LevelBounds
const CAMERA_COLOR : Color = Color(1.0, 0.2, 0.8)
const DASH_LENGTH : float = 48.0

# Thick enough to see while zoomed out in the editor
const LINE_WIDTH : float = 8.0
#endregion


#region / export variables
@export_group("Zone Size")
@export_range(32, 7000, 4, "or_greater", "suffix:px") var width : int = 640 :
	set(value):
		width = value
		_update_shape()

@export_range(32, 5000, 4, "or_greater", "suffix:px") var height : int = 480 :
	set(value):
		height = value
		_update_shape()

# How much further than LevelBounds the camera can go on each side.
# Negative numbers make that side tighter instead
@export_group("Extra Camera Space")
@export_range(-3000, 3000, 4, "or_less", "or_greater", "suffix:px") var extra_left : int = 0
@export_range(-3000, 3000, 4, "or_less", "or_greater", "suffix:px") var extra_top : int = 0
@export_range(-3000, 3000, 4, "or_less", "or_greater", "suffix:px") var extra_right : int = 0
@export_range(-3000, 3000, 4, "or_less", "or_greater", "suffix:px") var extra_bottom : int = 0

@export_group("Camera View")
# 1 = normal, above 1 = closer, below 1 = shows more of the level
@export_range(0.5, 2.0, 0.05) var zoom_amount : float = 1.0

# Moves the view. Negative y looks up, positive y looks down
@export var camera_shift : Vector2 = Vector2.ZERO

# How long the camera takes to move here, or back to normal when the player leaves
@export_range(0.05, 5.0, 0.05, "suffix:s") var move_time : float = 1.0
#endregion


#region / standard variables
var level_bounds : LevelBounds

# True just after the level starts, see get_move_time()
var is_new : bool = true
#endregion


#region / on-ready variables
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
#endregion


func _ready() -> void:
	# Every zone needs its own box, because a copy would share the same size
	collision_shape.shape = RectangleShape2D.new()
	_update_shape()

	level_bounds = _find_level_bounds()

	# Only the editor needs to keep redrawing the boxes
	set_process(Engine.is_editor_hint())
	if(Engine.is_editor_hint()):
		# Draw the boxes on top of the tiles
		z_index = 256
		return

	if(level_bounds == null):
		push_warning("CameraZone needs a LevelBounds in the same level")
		return

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	# Doesn't count while the game is paused, like during a level change
	get_tree().create_timer(0.25, false).timeout.connect(_on_start_over)


func _process(_delta : float) -> void:
	queue_redraw()


func _exit_tree() -> void:
	if(Engine.is_editor_hint()):
		return

	var camera : PlayerCamera = _get_camera()
	if(camera):
		camera.forget_zone(self)


func _on_body_entered(body : Node2D) -> void:
	var camera : PlayerCamera = _get_camera()
	if(body is Player && camera):
		camera.enter_zone(self)


func _on_body_exited(body : Node2D) -> void:
	# Removing the level also counts as leaving, _exit_tree() deals with that
	if(!is_inside_tree()):
		return

	var camera : PlayerCamera = _get_camera()
	if(body is Player && camera):
		camera.exit_zone(self)


func _on_start_over() -> void:
	is_new = false


# A player who starts the level inside a zone should see its view right away
func get_move_time() -> float:
	if(is_new):
		return 0.0

	return move_time


func _get_camera() -> PlayerCamera:
	return get_viewport().get_camera_2d() as PlayerCamera


# The limits that LevelBounds gives the camera
func get_normal_rect() -> Rect2i:
	return Rect2i(Vector2i(level_bounds.global_position),
		Vector2i(level_bounds.width, level_bounds.height))


# The limits while the player is in this zone
func get_camera_rect() -> Rect2i:
	return get_normal_rect().grow_individual(extra_left, extra_top, extra_right, extra_bottom)


func _find_level_bounds() -> LevelBounds:
	# owner is the level this zone was placed in
	if(owner == null):
		return null

	for c in owner.get_children():
		if(c is LevelBounds):
			return c

	return null


# The node's origin is the top left corner, same as LevelBounds
func _update_shape() -> void:
	# Setters can run while the scene is still loading, before the child node exists
	if(!is_node_ready()):
		return

	collision_shape.shape.size = Vector2(width, height)
	collision_shape.position = Vector2(width, height) / 2.0


func _draw() -> void:
	if(!Engine.is_editor_hint()):
		return

	var zone : Rect2 = Rect2(0, 0, width, height)
	draw_rect(zone, Color(ZONE_COLOR, 0.08))
	draw_rect(zone, ZONE_COLOR, false, LINE_WIDTH)

	if(!is_instance_valid(level_bounds)):
		level_bounds = _find_level_bounds()

	if(level_bounds):
		var camera_rect : Rect2 = Rect2(get_camera_rect())
		camera_rect.position -= global_position
		_draw_dashed_rect(camera_rect, CAMERA_COLOR)


func _draw_dashed_rect(rect : Rect2, color : Color) -> void:
	var top_right : Vector2 = Vector2(rect.end.x, rect.position.y)
	var bottom_left : Vector2 = Vector2(rect.position.x, rect.end.y)

	draw_dashed_line(rect.position, top_right, color, LINE_WIDTH, DASH_LENGTH)
	draw_dashed_line(top_right, rect.end, color, LINE_WIDTH, DASH_LENGTH)
	draw_dashed_line(rect.end, bottom_left, color, LINE_WIDTH, DASH_LENGTH)
	draw_dashed_line(bottom_left, rect.position, color, LINE_WIDTH, DASH_LENGTH)


func _get_configuration_warnings() -> PackedStringArray:
	# Don't warn while editing camera_zone.tscn itself
	if(get_tree().edited_scene_root == self || _find_level_bounds()):
		return []

	return ["Needs a LevelBounds in the same level"]
