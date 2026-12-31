@tool
@icon("res://Assets/icons/map_node.svg")
class_name MapNode extends Control


#region / constant variables
# The factor by which each level scales
const SCALE_FACTOR : float = 16
const PLAYER_CENTER_OFFSET : Vector2 = Vector2(0, -107)  # about 3 px higher on the map

# Moves the dot on the map, in map pixels (negative y = up)
const INDICATOR_NUDGE : Vector2 = Vector2(0, -3)

const BLOCK_LENGTH : float = 6      # how long each exit gap is (map pixels)
const BLOCK_THICKNESS : float = 4  # must match the border thickness
#endregion


#region / export variables
@export_file("*.tscn") var linked_scene : String : set = _on_scene_set
@export_tool_button("Update") var update_node_action = update_node

@export var entrances_top : Array[float] = []
@export var entrances_right : Array[float] = []
@export var entrances_left : Array[float] = []
@export var entrances_bottom : Array[float] = []

@export_storage var indicator_offset : Vector2 = Vector2.ZERO
#endregion


#region / on-ready variables
@onready var level_name_label: Label = %LevelNameLabel
@onready var transition_blocks: Control = %TransitionBlocks
#endregion


func _ready() -> void:
	if(Engine.is_editor_hint()):
		return

	level_name_label.queue_free()
	create_transition_blocks()
	if(!SaveManager.is_area_discovered(linked_scene)):
		visible = false

	if(SceneManager.current_scene_uid == linked_scene):
		display_player_location()


func _on_scene_set(value : String) -> void:
	if(linked_scene != value):
		linked_scene = value
		if(Engine.is_editor_hint()):
			update_node()


func update_node() -> void:
	var new_size : Vector2 = Vector2(1920,1080)
	var transitions : Array [LevelTransition] = []

	if(ResourceLoader.exists(linked_scene)):
		var packed_scene : PackedScene = ResourceLoader.load(linked_scene) as PackedScene
		if(packed_scene):
			var instance = packed_scene.instantiate()
			if(instance):
				update_node_label(instance)

				# The whole level, because exits are often grouped under another node
				for c in instance.find_children("*", "", true, false):
					if(c is LevelBounds):
						new_size = Vector2(c.width, c.height)
						indicator_offset = get_level_position(c)
						pass
					elif(c is LevelTransition):
						transitions.append(c)

						pass

				instance.queue_free()

	# DO SOMETHING
	size = (new_size / SCALE_FACTOR).round()
	create_entrance_data(transitions)
	create_transition_blocks()
	pass


func update_node_label(scene : Node) -> void:
	if(!level_name_label):
		level_name_label = $LevelNameLabel

	# These run every time, not only when the label was missing
	var level_name : String = scene.scene_file_path.get_file().get_basename()
	level_name_label.text = level_name

	pass


func create_entrance_data(transitions : Array[LevelTransition]) -> void:
	entrances_left.clear()
	entrances_right.clear()
	entrances_top.clear()
	entrances_bottom.clear()

	for t in transitions:
		var pos : Vector2 = (get_level_position(t) - indicator_offset) / SCALE_FACTOR

		if(t.location == LevelTransition.SIDE.LEFT):
			var offset : float = clampf(pos.y - 3, 2.0, self.size.y - 5)
			entrances_left.append(offset)
		elif(t.location == LevelTransition.SIDE.RIGHT):
			var offset : float = clampf(pos.y - 3, 2.0, self.size.y - 5)
			entrances_right.append(offset)
		elif(t.location == LevelTransition.SIDE.TOP):
			var offset : float = clampf(pos.x, 2.0, self.size.x - 5)
			entrances_top.append(offset)
		elif(t.location == LevelTransition.SIDE.BOTTOM):
			var offset : float = clampf(pos.x, 2.0, self.size.x - 5)
			entrances_bottom.append(offset)

	pass


# Where a node is in its level, counting every parent it is grouped under.
# global_position only works for nodes that are in the scene tree
func get_level_position(node : Node2D) -> Vector2:
	var total : Transform2D = Transform2D.IDENTITY
	var current : Node = node

	while(current is Node2D):
		total = current.transform * total
		current = current.get_parent()

	return total.origin


func create_transition_blocks() -> void:
	if(!transition_blocks):
		transition_blocks = $TransitionBlocks

	for c in transition_blocks.get_children():
		c.queue_free()

	# Keeps a longer block centered where the old 3-px block was
	var shift : float = 4 + (BLOCK_LENGTH - 3) / 2.0

	for t in entrances_left:
		var block : ColorRect = add_block()
		block.size = Vector2(BLOCK_THICKNESS, BLOCK_LENGTH)
		block.position = Vector2(0, t - shift)

	for t in entrances_right:
		var block : ColorRect = add_block()
		block.size = Vector2(BLOCK_THICKNESS, BLOCK_LENGTH)
		block.position = Vector2(size.x - BLOCK_THICKNESS, t - shift)

	for t in entrances_top:
		var block : ColorRect = add_block()
		block.size = Vector2(BLOCK_LENGTH, BLOCK_THICKNESS)
		block.position = Vector2(t - shift, 0)

	for t in entrances_bottom:
		var block : ColorRect = add_block()
		block.size = Vector2(BLOCK_LENGTH, BLOCK_THICKNESS)
		block.position = Vector2(t - shift, size.y - BLOCK_THICKNESS)


func add_block() -> ColorRect:
	var block : ColorRect = ColorRect.new()
	transition_blocks.add_child(block)
	block.custom_minimum_size.x = 1
	block.custom_minimum_size.y = 1
	return block


func display_player_location() -> void:
	var player : Player = get_tree().get_first_node_in_group("Player")
	if(player == null):
		return

	var i : Control = %PlayerIndicator
	var pos : Vector2 = position
	pos += (player.global_position + PLAYER_CENTER_OFFSET - indicator_offset) / SCALE_FACTOR

	var clamper : Vector2 = Vector2(3, 3)
	pos = pos.clamp(position + clamper, position + size - clamper)

	i.position = pos + INDICATOR_NUDGE
