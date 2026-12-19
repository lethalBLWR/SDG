@tool
@icon ("res://General/Icons/level_transition.svg")

class_name LevelTransition extends Node2D

# A special variable that allows for it to be referenced by name, using strings work but this is 
# technically easier
enum SIDE{LEFT, RIGHT, TOP, BOTTOM}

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

@onready var area_2d: Area2D = $Area2D


func _ready() -> void:
	if(Engine.is_editor_hint()): 
		return
	apply_area_settings()
	SceneManager.new_scene_ready.connect(_on_new_scene_ready)
	SceneManager.load_scene_finished.connect(_on_load_scene_finished)
	# A signal that  fires a signal whenever a player enters the scene
	area_2d.body_entered.connect(_on_player_entered)
		

func _on_new_scene_ready(target_name : String, offset : Vector2) -> void: 
	if(target_name == name): 
			var player : Node = get_tree().get_first_node_in_group("Player")
			player.global_position = global_position + offset 
	pass 


func _on_load_scene_finished() -> void: 
	area_2d.monitoring = false 
	# Wait two frames in order to deal with the transition being behind some 
	# frames
	await get_tree().physics_frame
	await get_tree().physics_frame
	area_2d.monitoring = true 
	pass

func _on_player_entered(player: Node2D) -> void: 
	# Vector 2 value is based on radius of the player's hitbox multiplied by 2
	# and acts as the offeset for the x value of the player
	print(name, " triggered by player before transition ", player.global_position)
	SceneManager.transition_scene(target_level, target_area_name, 
		get_offset(player), get_level_transition())
	print(name, " triggered by player after transition ", player.global_position)	
	
	pass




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
	pass 
	
	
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
