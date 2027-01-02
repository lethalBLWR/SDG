@tool
@icon("res://Assets/icons/level_transition.svg")

class_name LevelTransition extends Node2D

# A special variable that allows for it to be referenced by name, using strings work but this is
# technically easier
enum SIDE{LEFT, RIGHT, TOP, BOTTOM}

# Empty space left between the player and the Area2D when they arrive, in pixels
const ARRIVAL_GAP : float = 8.0


#region / export variables
# "or greater variable tells Godot that of user inputs something larger than 16, just accept it
@export_range(2, 16, 1, "or_greater") var size: int = 2 :
	set(value):
		size = value
		apply_area_settings()

@export var location: SIDE = SIDE.LEFT :
	# Setting the value based on location
	set(value):
		location = value
		apply_area_settings()

@export_file("*.tscn") var target_level: String = ""
@export var target_area_name: String = "LevelTransition"

# The finish line of the tutorial: going through stops the timer
@export var finishes_tutorial : bool = false
#endregion


#region / on-ready variables
@onready var area_2d: Area2D = $Area2D
#endregion


func _ready() -> void:
	if(Engine.is_editor_hint()):
		return

	apply_area_settings()

	# Side exits with no target level yet are just walls
	if(target_level == "" && (location == SIDE.LEFT || location == SIDE.RIGHT)):
		_add_wall()

	SceneManager.new_scene_ready.connect(_on_new_scene_ready)
	SceneManager.load_scene_finished.connect(_on_load_scene_finished)

	# A signal that  fires a signal whenever a player enters the scene
	area_2d.body_entered.connect(_on_player_entered)


func _on_new_scene_ready(target_name : String, offset : Vector2) -> void:
	if(target_name == name):
		var player : Player = get_tree().get_first_node_in_group("Player")

		# An exit over a hole would drop the player straight back down. Give it a
		# Marker2D child named "ArrivalSpot" to choose where they stand instead
		var spot : Node2D = get_node_or_null("ArrivalSpot")
		if(spot):
			player.teleport(spot.global_position)
			return

		player.global_position = global_position + offset
		_move_out_of_area(player)

		# So the player isn't drawn sliding here from where they were in the last level
		player.reset_physics_interpolation()


# Moves the player into the level until their whole body is outside of the Area2D.
# If any part still touches it, they get sent straight back to the level they came from
func _move_out_of_area(player : Node2D) -> void:
	# This exit doesn't lead anywhere, so touching it does nothing
	if(target_level == ""):
		return

	var area : Rect2 = _get_global_rect(area_2d.get_node("CollisionShape2D"))
	var body : Rect2 = _get_global_rect(player.get_node("%CollisionStand"))

	# maxf and minf with 0 = don't move if they are already far enough away
	match location:
		SIDE.LEFT:
			player.global_position.x += maxf(area.end.x + ARRIVAL_GAP - body.position.x, 0.0)
		SIDE.RIGHT:
			player.global_position.x += minf(area.position.x - ARRIVAL_GAP - body.end.x, 0.0)
		SIDE.TOP:
			player.global_position.y += maxf(area.end.y + ARRIVAL_GAP - body.position.y, 0.0)
		SIDE.BOTTOM:
			player.global_position.y += minf(area.position.y - ARRIVAL_GAP - body.end.y, 0.0)


# The box around a collision shape, measured in the level's pixels
func _get_global_rect(shape_node : CollisionShape2D) -> Rect2:
	return shape_node.global_transform * shape_node.shape.get_rect()


func _on_load_scene_finished() -> void:
	area_2d.monitoring = false

	# Wait two frames in order to deal with the transition being behind some
	# frames
	await get_tree().physics_frame
	await get_tree().physics_frame

	area_2d.monitoring = true


func _on_player_entered(player: Node2D) -> void:
	# Nowhere to go yet
	if(target_level == ""):
		return

	if(finishes_tutorial && player is Player && !SceneManager.is_transitioning):
		SaveManager.finish_tutorial()

	SceneManager.transition_scene(target_level, target_area_name,
		get_offset(player), get_level_transition())


# Blocks the exit with a solid box that is as big as the Area2D
func _add_wall() -> void:
	var rect : RectangleShape2D = RectangleShape2D.new()
	rect.size = area_2d.get_node("CollisionShape2D").shape.size * area_2d.scale.abs()

	var shape_node : CollisionShape2D = CollisionShape2D.new()
	shape_node.shape = rect
	shape_node.position = area_2d.get_node("CollisionShape2D").position * area_2d.scale

	var wall : StaticBody2D = StaticBody2D.new()
	wall.collision_layer = 1   # Ground
	wall.collision_mask = 0

	wall.add_child(shape_node)
	add_child(wall)


func apply_area_settings() -> void:
	area_2d= get_node_or_null("Area2D")

	if(!area_2d):
		return
	elif(location == SIDE.LEFT || location == SIDE.RIGHT):
		area_2d.scale.y = size

		if(location == SIDE.LEFT):
			area_2d.scale.x = -1
		else:
			area_2d.scale.x = 1
	else:
		area_2d.scale.x = size

		if(location == SIDE.TOP):
			area_2d.scale.y = -1
		else:
			area_2d.scale.y = 1


func get_offset(player : Node2D) -> Vector2:
	var offset : Vector2 = Vector2.ZERO
	var player_pos : =  player.global_position

	if(location == SIDE.LEFT || location == SIDE.RIGHT):
		offset.y = player_pos.y - self.global_position.y
		if(location == SIDE.LEFT):
			offset.x = -48
		else:
			offset.x = 48
	else:
		# Keep the player's horizontal position relative to the transition
		offset.x = player_pos.x - self.global_position.x
		if(location == SIDE.TOP):
			offset.y = -2
		else:
			offset.y = 122

	return offset


func get_level_transition() -> String:
	match location:
		SIDE.LEFT:
			return "left"
		SIDE.RIGHT:
			return "right"
		SIDE.TOP:
			return "up"

		#Default case
		_:
			return "down"
