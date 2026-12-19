extends Node

var current_save_slot : int = 0
var save_data : Dictionary
var discovered_areas : Array = [] 
var persistent_data : Dictionary = {}
const SAVE_SLOTS : Array [String] = [
	"save_1", "save_2", "save_3"
]
var current_slot : int = 0


func _ready() -> void: 
	SceneManager.scene_entered.connect(_on_scene_entered)
	pass


func _unhandled_input(event: InputEvent) -> void:
	if(event is InputEventKey && event.pressed && !event.is_echo()):
		if(event.keycode == KEY_F5):
			save_game()
			print("Game Saved")
		elif(event.keycode == KEY_F7):
			load_game(current_slot)
			print("Game Loaded")
		elif(event.keycode == KEY_1):
			current_slot = 0
			print("Switched to save slot 1")
		elif(event.keycode == KEY_2):
			current_slot = 1
			print("Switched to save slot 2")
		elif(event.keycode == KEY_3):
			current_slot = 2
			print("Switched to save slot 3")

	pass



func _create_new_game_save(current_slot : int) -> void: 
	
	self.current_slot = current_slot      # member = the slot that was picked
	current_save_slot = current_slot
	discovered_areas.clear()
	persistent_data.clear()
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
	var save_file = FileAccess.open(get_file_name(current_slot), FileAccess.WRITE)
	save_file.store_line(JSON.stringify(save_data))
	save_file.close()
	load_game(current_slot)
	
	pass


func save_game() -> void: 
	
	var player : Player = get_tree().get_first_node_in_group("Player")
	if (player == null):
		push_warning("save_game() called with no Player in the scene")
		return
	save_data = {
		"scene_path" : SceneManager.current_scene_uid,
		"x" : player.global_position.x,
		"y" : player.global_position.y,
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
	var save_file = FileAccess.open(get_file_name(current_slot), FileAccess.WRITE)
	save_file.store_line(JSON.stringify(save_data))
	pass
	
	
func load_game(save : int) -> void: 
	if SceneManager.is_transitioning:
		return
	current_slot = save                  
	current_save_slot = save
	if !FileAccess.file_exists(get_file_name(save)):
		return

	var save_file = FileAccess.open(get_file_name(save), FileAccess.READ)
	var parsed_data = JSON.parse_string(save_file.get_line())
	if parsed_data == null:
		push_error("Save file %d is corrupt" % save)   # was `slot`, which doesn't exist
		return
	save_data = parsed_data                             # missing: without this, the file you just read is ignored

	persistent_data = save_data.get("persistent_data", {})
	discovered_areas = save_data.get("discovered_areas", [])
	
	var scene_path : String = save_data.get("scene_path",
	"uid://llia643ud580")
	SceneManager.transition_scene(scene_path,"", Vector2.ZERO, "up")
	await SceneManager.new_scene_ready
	set_up_player()
	pass

func set_up_player() -> void: 
	var player : Player = null
	while(!player): 
		player = get_tree().get_first_node_in_group("Player")
		await get_tree().process_frame
	player.max_hp = save_data.get("max_hp", 20)
	player.hp = save_data.get("hp", 20)
	player.dash = save_data.get("dash", false)
	player.rewind = save_data.get("rewind", false)
	player.weapon_swap = save_data.get("weapon_swap", false)    
	player.wall_jump = save_data.get("wall_jump", false)
	player.pocket_anchor = save_data.get("pocket_anchor", false)
	player.double_jump = save_data.get("double_jump",false)
	player.global_position = Vector2(
		save_data.get("x", 0),
		save_data.get("y",0)
	)
	
	pass


func get_file_name(current_slot : int) -> String: 
	return "user://" + SAVE_SLOTS[current_slot] + ".sav"





func save_file_exists(current_save : int) -> bool:
	
	return FileAccess.file_exists(get_file_name(current_save))   


func is_area_discovered(scene_uid : String) -> bool: 
	return discovered_areas.has(scene_uid)


func _on_scene_entered(scene_uid : String) -> void: 
	if(discovered_areas.has(scene_uid)): 
		return 
	else: 
		discovered_areas.append(scene_uid)
	
	pass
