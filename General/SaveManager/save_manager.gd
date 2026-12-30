extends Node


#region / constant variables
const CONFIG_FILE_PATH = "user://settings.cfg"
const TITLE_SCREEN_PATH : String = "res://TitleScreen/TitleScreen.tscn"
const PLAYER_PATH : String = "res://Player/player.tscn"

# TutortialStart, where the player learns the basics
const NEW_GAME_SCENE : String = "uid://vdryvomxjb33"
const NEW_GAME_POSITION : Vector2 = Vector2(128, 5)

const SAVE_SLOTS : Array [String] = [
	"save_1", "save_2", "save_3"
]
#endregion


#region / standard variables
var current_save_slot : int = 0
var save_data : Dictionary

var discovered_areas : Array = []
var persistent_data : Dictionary = {}
var current_slot : int = 0
#endregion


func _ready() -> void:
	load_configuration()
	SceneManager.scene_entered.connect(_on_scene_entered)
	pass


func _unhandled_input(event: InputEvent) -> void:
	if(!OS.is_debug_build()):
		return

	if(event is InputEventKey && event.pressed && !event.is_echo()):
		if(event.keycode == KEY_F5):
			save_game()
		elif(event.keycode == KEY_F7):
			load_game(current_slot)


func _create_new_game_save(slot  : int) -> void:
	self.current_slot = slot       # member = the slot that was picked
	current_save_slot = slot

	discovered_areas.clear()
	persistent_data.clear()

	discovered_areas.append(NEW_GAME_SCENE)

	save_data = {
		"scene_path" : NEW_GAME_SCENE,
		"x" : NEW_GAME_POSITION.x,
		"y" : NEW_GAME_POSITION.y,
		"hp" : 40,
		"max_hp" : 40,
		"dash" : false,
		"rewind" : false,
		"weapon_swap" : false,
		"pocket_anchor" : false,
		"double_jump" : false,
		"wall_jump" : false,
		"sand" : 0,
		"ephemera" : 0,
		"weapon_slot" : PlayerWeapons.Slot.SAND,
		"radiate_selected" : false,
		"discovered_areas" : discovered_areas,
		"persistent_data" : persistent_data,
	}

	if(!write_save()):
		return

	load_game(slot)

	pass


# Returns true only if the game really was saved, so the save point can tell the player
func save_game() -> bool:
	var player : Player = get_tree().get_first_node_in_group("Player")
	if(player == null):
		push_warning("save_game() called with no Player in the scene")
		return false

	# Loading a save with 0 hp would kill the player right away
	if(player.hp <= 0):
		return false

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
		"sand" : player.kairomancy.sand,
		"ephemera" : player.kairomancy.ephemera,
		"weapon_slot" : player.weapons.current_slot,
		"radiate_selected" : player.kairomancy.selected_spell == player.kairomancy.radiate,
		"discovered_areas" : discovered_areas,
		"persistent_data" : persistent_data,
	}

	return write_save()


# Writes save_data to the current slot. Returns false if the file can't be opened or
# written, like on a full disk, so the game keeps running instead of crashing
func write_save() -> bool:
	var save_file : FileAccess = FileAccess.open(get_file_name(current_slot), FileAccess.WRITE)
	if(save_file == null):
		push_error("Couldn't save the game: %s" % error_string(FileAccess.get_open_error()))
		return false

	save_file.store_line(JSON.stringify(save_data))

	# A full disk only shows up once the text is really written, which flush() does
	save_file.flush()
	var error : Error = save_file.get_error()
	save_file.close()

	if(error != OK):
		push_error("Couldn't save the game: %s" % error_string(error))
		return false

	return true


func load_game(save : int) -> void:
	if(SceneManager.is_transitioning):
		return

	# Read it before changing anything, so a broken save can't wipe the current progress
	var loaded_data : Dictionary = read_save(save)
	if(loaded_data.is_empty()):
		return

	current_slot = save
	current_save_slot = save
	save_data = loaded_data

	persistent_data = save_data.get("persistent_data", {})
	discovered_areas = save_data.get("discovered_areas", [])

	var scene_path : String = save_data.get("scene_path", NEW_GAME_SCENE)

	# The level was deleted or renamed since this save. Start at the beginning, but
	# keep everything else the player had
	if(!level_exists(scene_path)):
		push_warning("Save %d is in a level that doesn't exist anymore" % save)
		scene_path = NEW_GAME_SCENE
		save_data["x"] = NEW_GAME_POSITION.x
		save_data["y"] = NEW_GAME_POSITION.y

	# Set up the player when the new scene is ready (before the fade out).
	# If the scene change fails, new_scene_ready never fires, so remove the
	# connection instead of waiting on it forever.
	SceneManager.new_scene_ready.connect(_on_load_scene_ready, CONNECT_ONE_SHOT)
	var changed : bool = await SceneManager.transition_scene(scene_path, "", Vector2.ZERO, "up")
	if(!changed && SceneManager.new_scene_ready.is_connected(_on_load_scene_ready)):
		SceneManager.new_scene_ready.disconnect(_on_load_scene_ready)

	pass


func _on_load_scene_ready(_target_name : String, _offset : Vector2) -> void:
	set_up_player()


func set_up_player() -> void:
	var player : Player = get_tree().get_first_node_in_group("Player")

	# Some levels (like level_2) don't have their own player, so add one when
	# they are loaded straight from the title screen
	if(player == null):
		player = load(PLAYER_PATH).instantiate()
		get_tree().current_scene.add_child(player)

	await get_tree().process_frame

	player.max_hp = save_data.get("max_hp", 20)
	player.hp = save_data.get("hp", 20)

	player.dash = save_data.get("dash", false)
	player.rewind = save_data.get("rewind", false)
	player.weapon_swap = save_data.get("weapon_swap", false)
	player.wall_jump = save_data.get("wall_jump", false)
	player.pocket_anchor = save_data.get("pocket_anchor", false)
	player.double_jump = save_data.get("double_jump",false)

	# The save decides which abilities there are, so forget the ones from before
	player.removed_abilities.clear()
	player.update_test_tools()

	player.global_position = Vector2(
		save_data.get("x", 0),
		save_data.get("y",0)
	)

	player.revive()

	# After revive(), because that stops the spells that were still using these up.
	# Saves from before these were added start empty
	player.kairomancy.sand = save_data.get("sand", 0)
	player.kairomancy.ephemera = save_data.get("ephemera", 0)

	if(save_data.get("radiate_selected", false)):
		player.kairomancy.select_spell(player.kairomancy.radiate)
	else:
		player.kairomancy.select_spell(player.kairomancy.bask)

	# Without the ability the player couldn't swap back, so always give them the sand weapon.
	# int() because numbers come back from the save file as floats
	if(player.weapon_swap):
		player.weapons.equip(int(save_data.get("weapon_slot", PlayerWeapons.Slot.SAND)) as PlayerWeapons.Slot)
	else:
		player.weapons.equip(PlayerWeapons.Slot.SAND)

	pass


func get_file_name(slot : int) -> String:
	return "user://" + SAVE_SLOTS[slot ] + ".sav"


func save_file_exists(current_save : int) -> bool:
	return FileAccess.file_exists(get_file_name(current_save))


# Everything in a save file, or an empty Dictionary if it's missing or corrupt
func read_save(slot : int) -> Dictionary:
	if(!save_file_exists(slot)):
		return {}

	var save_file : FileAccess = FileAccess.open(get_file_name(slot), FileAccess.READ)
	if(save_file == null):
		return {}

	var json : JSON = JSON.new()
	if(json.parse(save_file.get_line()) != OK || json.data is not Dictionary):
		return {}

	return json.data


func can_load(slot : int) -> bool:
	return !read_save(slot).is_empty()


func level_exists(scene_path : String) -> bool:
	if(scene_path.begins_with("uid://")):
		return ResourceUID.has_id(ResourceUID.text_to_id(scene_path))

	return ResourceLoader.exists(scene_path)


func is_area_discovered(scene_uid : String) -> bool:
	return discovered_areas.has(scene_uid)


func _on_scene_entered(scene_uid : String) -> void:
	# The title screen isn't a map area
	if(scene_uid == ResourceUID.path_to_uid(TITLE_SCREEN_PATH)):
		return

	if(discovered_areas.has(scene_uid)):
		return
	else:
		discovered_areas.append(scene_uid)

	pass


func save_configuration() -> void:
	var config := ConfigFile.new()

	config.set_value("audio", "music", AudioServer.get_bus_volume_linear(2))
	config.set_value("audio", "sfx", AudioServer.get_bus_volume_linear(3))
	config.set_value("audio", "ui", AudioServer.get_bus_volume_linear(4))

	config.save(CONFIG_FILE_PATH)


func load_configuration() -> void:
	var config := ConfigFile.new()
	var err = config.load(CONFIG_FILE_PATH)

	if(err != OK):
		AudioServer.set_bus_volume_linear(2,0.8)
		AudioServer.set_bus_volume_linear(3, 1.0)
		AudioServer.set_bus_volume_linear(4, 1.0)

		save_configuration()
		return

	AudioServer.set_bus_volume_linear(2,config.get_value("audio", "music", 0.8))
	AudioServer.set_bus_volume_linear(3,config.get_value("audio", "sfx", 1.0))
	AudioServer.set_bus_volume_linear(4,config.get_value("audio", "ui", 1.0))

	pass
