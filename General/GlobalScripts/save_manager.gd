extends Node

var current__save_slot : int = 0
var save_data : Dictionary
var discovered_areas : Array = [] 
var persistent_data : Dictionary = {}


func _ready() -> void: 
	pass


func _unhandled_input(event: InputEvent) -> void:
	if (event is InputEvent && event.pressed):
		if(event.keycode == KEY_F5):
			save_game()
		elif(event.keycode == KEY_F7):
			load_game()
	pass



func _create_new_game_save() -> void: 
	var new_game_scene :String  =  "uid://llia643ud580"
	discovered_areas.append(new_game_scene)
	save_data = {
		"scene_path" : new_game_scene,
		"x" : -295,
		"y" : -25,
		"hp" : 20,
		"max_hp" : 20,
		"dash" : false,
		"rewind" : false,
		"weapon_swap" : false, 
		"pocket_anchor" : false,
		"double_jump" : false,
		"wall_jump" : false,
		"discovered_areas" : discovered_areas,
		"persistent_data" : persistent_data,
	}
		
	# Saving game data
	var save_file = FileAccess.open("user://save.sav", FileAccess.WRITE)
	save_file.store_line(JSON.stringify(save_data))
	pass


func save_game() -> void: 
	print("Save_game method was ran")
	var player : Player = get_tree().get_first_node_in_group("Player")
	save_data = {
		"scene_path" : SceneManager.current_scene_uid,
		"x" : player.global_position.x,
		"y" : player.global_position.x,
		"hp" : player.hp,
		"max_hp" : player.max_hp,
		"dash" : player.dash,
		"rewind" : player.rewind,
		"weapon_swap" : player.weapon_swap, 
		"pocket_anchor" : player.pocket_anchor,
		"double_jump" : player.double_jump,
		"wall_jump" : player.wall_jump,
		"discovered_areas" : discovered_areas,
		"persistent_data" : persistent_data,
	}
	var save_file = FileAccess.open("user://save.sav", FileAccess.WRITE)
	save_file.store_line(JSON.stringify(save_data))
	pass
	
	
func load_game() -> void: 
	print("Load_game method was ran")
	if(!FileAccess.file_exists("user://save.sav")): 
		return
	
	var save_file = FileAccess.open("user://save.sav", FileAccess.READ)
	save_data = JSON.parse_string(save_file.get_line())
	
	persistent_data = save_data.get("persistent_data", {})
	discovered_areas = save_data.get("discovered_areas" , [])
	
	var scene_path : String = save_data.get("scene_path",
	"uid://llia643ud580")
	SceneManager.transition_scene(scene_path,"", Vector2.ZERO, "up")
	set_up_player()
	pass

func set_up_player() -> void: 
	var player : Player = get_tree().get_first_node_in_group("Player")
	player.max_hp = save_data.get("max_hp", 20)
	player.hp = save_data.get("hp", 20)
	player.dash = save_data.get("dash", false)
	player.rewind = save_data.get("rewind", false)
	player.wall_jump = save_data.get("wall_jump", false)
	player.pocket_anchor = save_data.get("pocket_anchor", false)
	player.double_jump = save_data.get("double_jump",false)


	pass
