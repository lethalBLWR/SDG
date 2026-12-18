@tool
@icon("res://Assets/icons/map_node.svg")
class_name MapNode extends Control

# The factor by which each level scales 
const SCALE_FACTOR : float = 40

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
			var instance = packed_scene.instantiate()
			if(instance): 
				update_node_label(instance)
			for c in instance.get_children(): 
				if(c is LevelBounds): 
					new_size = Vector2(c.width, c.height)
					indicator_offset = c.position
					pass
				elif(c is LevelTransition): 
					transitions.append(c)
					
					pass
			instance.queue_free()
	
	# DO SOMETHING
	size = (new_size / SCALE_FACTOR).round()
	create_entrance_date(transitions)
	create_transition_blocks()
	pass
	
func update_node_label(Scene : Node) -> void: 
	
	
	pass
	
	
func create_entrance_date(transitions : Array[LevelTransition]) -> void: 
	
	
	
	
	
	pass
	
	
func create_transition_blocks() -> void:
	
	pass
