@tool
@icon ("res://Assets/icons/level_bounds.svg")

class_name LevelBounds extends Node2D


#region / constant variables
# A player who falls this far below the level found a way out of it, see _physics_process()
const FALL_MARGIN : float = 400.0
#endregion


#region / export variables
# 480 represents miniumum level size/camera size, 2048 represnts the largrest value that the canera
# can be used for a level.  32, is used to match grid size and the suffix shows that we are
# measuring in pixels
@export_range(480, 7000, 4, "suffix:pixels" ) var width : int = 1920 :
	set = _on_width_changed

@export_range(288, 5000, 4, "suffix:pixels" ) var height : int = 1080 :
	set = _on_height_changed
#endregion


func _ready() -> void:
	#Deal with the Z index
	z_index = 256

	# Checking if whether we are in the editor
	if(Engine.is_editor_hint()):
		set_physics_process(false)
		return

	var _camera : Camera2D = null
	while!(_camera):
		await get_tree().process_frame

		# The level was removed while waiting
		if(!is_inside_tree()):
			return

		_camera = get_viewport().get_camera_2d()

	_camera.limit_left = int (global_position.x)
	_camera.limit_top = int (global_position.y)
	_camera.limit_right = int (global_position.x) + width
	_camera.limit_bottom = int (global_position.y) + height

	pass


# A safety net for holes that have no OutOfBounds, so the player can't fall forever
func _physics_process(_delta : float) -> void:
	var player : Player = get_tree().get_first_node_in_group("Player")
	if(player && player.global_position.y > global_position.y + height + FALL_MARGIN):
		player.respawn_tracker.respawn()


# A function called by Godot whenever, queue redraw is called, which allows
# for a sqaure that shows the level bounds to be visible
func _draw() -> void:
	if(Engine.is_editor_hint()):
		var r : Rect2 = Rect2(Vector2.ZERO, Vector2(width, height) )
		draw_rect(r,Color(0.494, 0.334, 0.0, 0.6), false, 3)
		draw_rect(r,Color(0.923, 0.961, 0.0, 1.0), false, 1)

	pass


func _on_width_changed(new_width: int) -> void:
	width = new_width
	queue_redraw()
	pass


func _on_height_changed(new_height: int) -> void:
	height = new_height
	queue_redraw()
	pass
