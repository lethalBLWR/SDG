extends Node


#region / constant variables
const CONFIG_FILE_PATH = "user://settings.cfg"

# Separate from the saves, so the fastest time counts for every slot and is never replaced
const RECORDS_FILE_PATH : String = "user://records.cfg"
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
var save_data : Dictionary

# The tests change this, so they never touch the real saves (see tests/run_tests.gd)
var save_folder : String = "user://"

var discovered_areas : Array = []
var persistent_data : Dictionary = {}
var current_slot : int = 0

# How long this save has been played, in seconds. Kept in the save file
var play_time : float = 0.0

# The timer stops for good once this is true. Kept in the save file
var is_tutorial_finished : bool = false

# Only games timed from the very start can set a record. Saves from before the timer, and
# levels that are run on their own, would be too fast
var is_full_run : bool = false

# The fastest tutorial of every save, in seconds. -1 = nobody finished it yet
var best_time : float = -1.0

# The fastest time of each room of the enemy rush, and of the whole run. See rush_run.gd
var best_rush_times : Dictionary = {}
#endregion


func _ready() -> void:
	load_configuration()
	load_records()
	SceneManager.scene_entered.connect(_on_scene_entered)


# Doesn't run while the game is paused, so menus and level changes don't count
func _process(delta : float) -> void:
	if(is_tutorial_finished):
		return

	# The enemy rush is optional and has its own timer
	if(RushRun.is_visiting()):
		return

	# There is no player on the title screen
	var player : Player = get_tree().get_first_node_in_group("Player")
	# can_process() is false while a statue has frozen the player
	if(player && player.hp > 0 && player.can_process()):
		play_time += delta


# Called by the exit at the end of the tutorial (see finishes_tutorial in LevelTransition)
func finish_tutorial() -> void:
	# Going back and through the exit again doesn't count
	if(is_tutorial_finished):
		return

	is_tutorial_finished = true

	var is_record : bool = update_best_time(play_time)
	Messages.tutorial_finished.emit(best_time, is_record, is_full_run)


# Called by the switch at the end of a challenge (see finishes_challenge in switch.gd)
func finish_challenge(challenge : String) -> void:
	persistent_data["challenge_" + challenge] = "done"
	Messages.challenge_finished.emit(challenge)


func is_challenge_done(challenge : String) -> bool:
	return persistent_data.get("challenge_" + challenge, "") == "done"


# Compares a finished time with the best one ever, and saves it right away if it is faster.
# Returns true if it is a new record
func update_best_time(new_time : float) -> bool:
	# Only runs that were timed from a new game are fair
	if(!is_full_run):
		return false

	# -1 = no record yet, so the first time always counts
	if(best_time >= 0 && new_time >= best_time):
		return false

	best_time = new_time
	save_records()
	return true


# The same for one room of the enemy rush, or the whole run
func update_best_rush_time(record : String, new_time : float) -> bool:
	if(best_rush_times.has(record) && new_time >= best_rush_times[record]):
		return false

	best_rush_times[record] = new_time
	save_records()
	return true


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
		"currency" : 0,
		"weapon_slot" : PlayerWeapons.Slot.SAND,
		"sand_weapon" : "",       # empty = the weapon the player starts with
		"ephemera_weapon" : "",
		"attached_runes" : [],
		"radiate_selected" : false,
		"play_time" : 0.0,
		"is_tutorial_finished" : false,
		"is_full_run" : true,
		"discovered_areas" : discovered_areas,
		"persistent_data" : persistent_data,
	}

	if(!write_save()):
		return

	load_game(slot)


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
		"currency" : player.currency,
		"weapon_slot" : player.weapons.current_slot,
		"sand_weapon" : player.weapons.sand_weapon.get_id(),
		"ephemera_weapon" : player.weapons.ephemera_weapon.get_id(),
		"attached_runes" : player.runes.get_attached_ids(),
		"radiate_selected" : player.kairomancy.selected_spell == player.kairomancy.radiate,
		"play_time" : play_time,
		"is_tutorial_finished" : is_tutorial_finished,
		"is_full_run" : is_full_run,
		"discovered_areas" : discovered_areas,
		"persistent_data" : persistent_data,
	}

	return write_save()


# Writes save_data to the current slot. Returns false if the file can't be opened or
# written, like on a full disk, so the game keeps running instead of crashing.
# Opening a file for writing empties it right away, so this writes to a second file first. The
# old save is only replaced once the new one is complete
func write_save() -> bool:
	var file_name : String = get_file_name(current_slot)
	var temporary_name : String = file_name + ".tmp"

	var save_file : FileAccess = FileAccess.open(temporary_name, FileAccess.WRITE)
	if(save_file == null):
		push_error("Couldn't save the game: %s" % error_string(FileAccess.get_open_error()))
		return false

	save_file.store_line(JSON.stringify(save_data))

	# A full disk only shows up once the text is really written, which flush() does
	save_file.flush()
	var error : Error = save_file.get_error()
	save_file.close()

	if(error == OK):
		error = DirAccess.rename_absolute(temporary_name, file_name)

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
	save_data = loaded_data

	persistent_data = save_data.get("persistent_data", {})
	discovered_areas = save_data.get("discovered_areas", [])

	# Saves from before the timer was added start at 0
	play_time = save_data.get("play_time", 0.0)
	is_tutorial_finished = save_data.get("is_tutorial_finished", false)
	is_full_run = save_data.get("is_full_run", false)
	Messages.red_coins_changed.emit()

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

	# Saves from before enemies dropped coins start at 0.
	# int() because numbers come back from the save file as floats
	player.currency = int(save_data.get("currency", 0))

	player.dash = save_data.get("dash", false)
	player.rewind = save_data.get("rewind", false)
	player.weapon_swap = save_data.get("weapon_swap", false)
	player.wall_jump = save_data.get("wall_jump", false)
	player.pocket_anchor = save_data.get("pocket_anchor", false)
	player.double_jump = save_data.get("double_jump",false)

	# The save decides which abilities there are, so forget the ones from before
	player.test_tools.removed_abilities.clear()
	player.test_tools.update()

	player.teleport(Vector2(save_data.get("x", 0), save_data.get("y", 0)))

	player.revive()

	# After revive(), because that stops the spells that were still using these up.
	# Saves from before these were added start empty
	player.kairomancy.sand = save_data.get("sand", 0)
	player.kairomancy.ephemera = save_data.get("ephemera", 0)

	if(save_data.get("radiate_selected", false)):
		player.kairomancy.select_spell(player.kairomancy.radiate)
	else:
		player.kairomancy.select_spell(player.kairomancy.bask)

	# Which ones the player owns is in persistent_data, so that has to be loaded before this
	player.weapons.load_weapons(
		save_data.get("sand_weapon", ""),
		save_data.get("ephemera_weapon", "")
	)
	player.runes.load_attached(save_data.get("attached_runes", []))

	# Without the ability the player couldn't swap back, so always give them the sand weapon.
	# int() because numbers come back from the save file as floats
	if(player.weapon_swap):
		player.weapons.equip(int(save_data.get("weapon_slot", PlayerWeapons.Slot.SAND)) as PlayerWeapons.Slot)
	else:
		player.weapons.equip(PlayerWeapons.Slot.SAND)


func get_file_name(slot : int) -> String:
	return save_folder + SAVE_SLOTS[slot] + ".sav"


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


# 75.5 -> "01:15.50", and "1:01:15.50" after an hour
func get_time_text(time : float) -> String:
	var hundredths : int = int(time * 100)
	var seconds : int = floori(hundredths / 100.0)
	var minutes : int = floori(seconds / 60.0)
	var hours : int = floori(minutes / 60.0)

	var text : String = "%02d:%02d.%02d" % [minutes % 60, seconds % 60, hundredths % 100]
	if(hours > 0):
		return "%d:%s" % [hours, text]

	return text


# Builds an ID like "uid://abc123/Doors/Door/Switch" from the level and where a node sits in
# it, so the save file can tell two switches, coins or breakables apart.
# Renaming or re-parenting the node gives it a new ID
func get_save_id(node : Node) -> String:
	# Made by code instead of placed in a level
	if(node.owner == null):
		return str(node.get_path())

	return ResourceUID.path_to_uid(node.owner.scene_file_path) + "/" + str(node.owner.get_path_to(node))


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


func save_records() -> void:
	var records : ConfigFile = ConfigFile.new()
	records.set_value("tutorial", "best_time", best_time)
	records.set_value("enemy_rush", "best_times", best_rush_times)

	var error : Error = records.save(RECORDS_FILE_PATH)
	if(error != OK):
		push_error("Couldn't save the fastest time: %s" % error_string(error))


# Keeps best_time at -1 if there is no file yet
func load_records() -> void:
	var records : ConfigFile = ConfigFile.new()
	if(records.load(RECORDS_FILE_PATH) == OK):
		best_time = records.get_value("tutorial", "best_time", -1.0)
		best_rush_times = records.get_value("enemy_rush", "best_times", {})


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
