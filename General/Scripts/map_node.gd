@tool
@icon("res://Assets/icons/map_node.svg")
class_name MapNode extends Control

# The factor by which each level scales 
const SCALE_FACTOR : float = 16

@export_file("*.tscn") var linked_scene : String : set = _on_scene_set
@export_tool_button("Update") var update_node_action = update_node

@export var entrances_top : Array[float] = []
@export var entrances_right : Array[float] = []
@export var entrances_left : Array[float] = []
@export var entrances_bottom : Array[float] = []


@onready var level_name_label: Label = %LevelNameLabel
@onready var transition_blocks: Control = %TransitionBlocks

var indicator_offset : Vector2 = Vector2.ZERO


func _ready() -> void:
	if(Engine.is_editor_hint()):
		pass
	else: 
		level_name_label.queue_free()

	
	
func _on_scene_set(value : String) -> void: 
	if(linked_scene != value): 
		linked_scene = value
		if(Engine.is_editor_hint()):
			update_node()	



func update_node() -> void: 
	var new_size : Vector2 = Vector2(1080,1920)
	var transitions : Array [LevelTransition] = []
	
	if(ResourceLoader.exists(linked_scene)):
		var packed_scene : PackedScene = ResourceLoader.load(linked_scene) as PackedScene
		if(packed_scene):
			print("has packed scene")
			var instance = packed_scene.instantiate()
			if(instance): 
				update_node_label(instance)
			for c in instance.get_children(): 
				print("checking child: ", c.name)
				if(c is LevelBounds): 
					print("has level bounds")
					new_size = Vector2(c.width, c.height)
					indicator_offset = c.position
					pass
				elif(c is LevelTransition): 
					print("has level transition")
					transitions.append(c)
					
					pass
			instance.queue_free()
	
	# DO SOMETHING
	size = (new_size / SCALE_FACTOR).round()
	print(name, " bounds: ", new_size, " -> map size: ", size)
	create_entrance_data(transitions)
	create_transition_blocks()
	pass
	
func update_node_label(scene : Node) -> void: 
	if (!level_name_label):
		level_name_label = $LevelNameLabel
		var level_name : String = scene.scene_file_path.get_file().get_basename()
		level_name_label.text = level_name
	
	pass
	
	
func create_entrance_data(transitions : Array[LevelTransition]) -> void: 
	for t in transitions:
		if(t.location == LevelTransition.SIDE.LEFT):
			var offset : float = clampf(
				self.size.y + (t.position.y - indicator_offset.y) / SCALE_FACTOR, 2.0, self.size.y - 2)
			entrances_left.append(offset)
			
		elif(t.location == LevelTransition.SIDE.RIGHT):
			var offset : float = clampf(
				self.size.y + (t.position.y - indicator_offset.y) / SCALE_FACTOR, 2.0, self.size.y - 2
			)
			entrances_right.append(offset)
		
		elif(t.location == LevelTransition.SIDE.TOP):
			var offset : float = clampf((t.position.x - indicator_offset.x) 
				/ SCALE_FACTOR, 2.0, self.size.y - 2)
			entrances_top.append(offset)
		
		elif(t.location == LevelTransition.SIDE.BOTTOM):
			var offset : float = clampf((t.position.x - indicator_offset.x)
			   / SCALE_FACTOR, 2.0, self.size.y - 2)
			entrances_bottom.append(offset)

	pass
	
	
func create_transition_blocks() -> void:
	
	pass
