extends Node
# Plays through the important parts of the game by itself and checks that they still work.
# Open run_tests.tscn and press F6. It takes about a minute, and the results are in the Output
# panel. Run it after a big change, and don't press anything while it runs.
#
# It uses its own save folder, so it never touches the real saves.
# To add a test: write a function that calls check(), and add it to _ready()


#region / constant variables
const PLAYER : PackedScene = preload("res://Player/player.tscn")
const LOADOUT_MENU : PackedScene = preload("res://General/UI/Loadout Menu/LoadoutMenu.tscn")
const TITLE_SCREEN : PackedScene = preload("res://TitleScreen/TitleScreen.tscn")

const SAVE_FOLDER : String = "user://tests/"
const TEST_SLOT : int = 0

const TUTORIAL : String = "res://Levels/StarterArea/Tutorial/TutortialStart.tscn"
const MOB_ROOM_1 : String = "res://Levels/StarterArea/MobRooms/mobroom1.tscn"
const MOB_ROOM_2 : String = "res://Levels/StarterArea/MobRooms/mobroom2.tscn"
const MOB_ROOM_4 : String = "res://Levels/StarterArea/MobRooms/mobroom4.tscn"
const LEVEL_1 : String = "res://Levels/StarterArea/level_1.tscn"
const RUSH_PREPARE : String = "res://Levels/EnemyRush/rush_0_prepare.tscn"
const RUSH_EASY : String = "res://Levels/EnemyRush/rush_1_easy.tscn"

const DUMMIES : Array[String] = [
	"res://General/LevelObjects/TestDummy/test_dummy.tscn",
	"res://General/LevelObjects/TestDummy/spiked_test_dummy.tscn",
]
#endregion


#region / standard variables
var passed : int = 0
var failed : int = 0

# The hint above the player right now
var hint : String = ""
#endregion


func _ready() -> void:
	# The tests have to go on while a menu or a level change pauses the game
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_up_save_folder()
	Messages.input_hint_changed.connect(_on_hint_changed)

	# Level changes delete the current scene, so move out of it first
	await get_tree().process_frame
	reparent(get_tree().root)
	var empty_level : Node = Node.new()
	get_tree().root.add_child(empty_level)
	get_tree().current_scene = empty_level

	await test_scripts()
	await test_levels()
	await test_coins()
	await test_saving()
	await test_replacing_a_save()
	await test_save_point()
	await test_switch()
	await test_abilities_and_rush()
	await test_weapon_statue()
	await test_loadout_sounds()
	await test_dummies()
	await test_pits()
	await test_test_tools()
	await test_death()
	await test_three_way_door()

	print("\n%d passed, %d failed" % [passed, failed])
	SaveManager.save_folder = "user://"
	get_tree().quit(mini(failed, 1))


#region // Helpers
func check(is_ok : bool, what : String) -> void:
	if(is_ok):
		passed += 1
		print("  ok    ", what)
	else:
		failed += 1
		printerr("  FAIL  ", what)


func set_up_save_folder() -> void:
	DirAccess.make_dir_absolute(SAVE_FOLDER)
	SaveManager.save_folder = SAVE_FOLDER
	SaveManager.current_slot = TEST_SLOT

	for slot in SaveManager.SAVE_SLOTS.size():
		DirAccess.remove_absolute(SaveManager.get_file_name(slot))


func wait(seconds : float) -> void:
	for i in int(seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame


# Every level starts with a healthy player who can't die or fall while being moved around
func go_to(level : String) -> void:
	await SceneManager.transition_scene(level, "", Vector2.ZERO, "up")
	if(get_player() == null):
		get_tree().current_scene.add_child(PLAYER.instantiate())

	await wait(0.3)
	get_player().hp = get_player().max_hp
	get_player().set_physics_process(false)


func get_player() -> Player:
	return get_tree().get_first_node_in_group("Player")


# The first node of this class in the level, or null
func find(type : String) -> Node:
	var nodes : Array[Node] = find_all(type)
	if(nodes.is_empty()):
		return null

	return nodes.front()


func find_all(type : String) -> Array[Node]:
	return get_tree().current_scene.find_children("*", type, true, false)


# Puts the middle of the player in the middle of an Area2D
func stand_in(area : Area2D) -> void:
	var shape : Node2D = area.find_children("*", "CollisionShape2D", true, false).front()
	get_player().teleport(shape.global_position - Player.CENTER)
	await wait(0.3)


func press(action : String) -> void:
	for is_pressed in [true, false]:
		var event : InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = is_pressed
		Input.parse_input_event(event)
		await get_tree().process_frame

	await wait(0.1)


func _on_hint_changed(new_hint : String) -> void:
	hint = new_hint
#endregion


#region // Tests
func test_scripts() -> void:
	print("Scripts")
	var broken : Array[String] = []
	find_broken_files("res://", broken)
	check(broken.is_empty(), "every script compiles " + str(broken))


func find_broken_files(folder : String, broken : Array[String]) -> void:
	for file in ResourceLoader.list_directory(folder):
		var path : String = folder.path_join(file)
		if(file.ends_with("/")):
			find_broken_files(path, broken)
		elif(file.get_extension() == "gd" && !path.contains("script_templates")):
			var script : GDScript = load(path)
			if(script == null || (!script.can_instantiate() && !script.is_abstract())):
				broken.append(path)


# An exit that leads to a name that doesn't exist would leave the player in the wrong place
func test_levels() -> void:
	print("Level exits")
	var levels : Array[String] = []
	find_levels("res://Levels/", levels)

	var exits : Dictionary = {}
	var names : Dictionary = {}

	for path in levels:
		var level : Node = load(path).instantiate()
		names[path] = []
		exits[path] = []

		for c in level.find_children("*", "LevelTransition", true, false):
			names[path].append(str(c.name))
			if(c.target_level != ""):
				exits[path].append([c.target_level, c.target_area_name])

		level.free()

	var wrong : Array[String] = []
	for path in exits:
		for exit in exits[path]:
			var target : String = ResourceUID.ensure_path(exit[0])
			if(!names.has(target) || !names[target].has(exit[1])):
				wrong.append("%s -> %s" % [path.get_file(), exit[1]])

	check(wrong.is_empty(), "every exit leads somewhere " + str(wrong))


func find_levels(folder : String, levels : Array[String]) -> void:
	for file in ResourceLoader.list_directory(folder):
		if(file.ends_with("/")):
			find_levels(folder.path_join(file), levels)
		elif(file.get_extension() == "tscn"):
			levels.append(folder.path_join(file))


func test_coins() -> void:
	print("Red coins")
	await go_to(TUTORIAL)
	check(RedCoin.get_total() > 0, "the coins are counted")
	check(PlayerHud.coin_label.text == "0/%d" % RedCoin.get_total(), "the HUD shows the amount")

	var coin : RedCoin = find("RedCoin")
	await stand_in(coin)
	check(RedCoin.get_collected() == 1, "touching a coin collects it")


func test_saving() -> void:
	print("Saving")
	get_player().currency = 7
	check(SaveManager.save_game(), "the game saves")
	var old_save : String = FileAccess.get_file_as_string(SaveManager.get_file_name(TEST_SLOT))

	# A folder with the name of the temporary file makes the next save fail
	var blocker : String = SaveManager.get_file_name(TEST_SLOT) + ".tmp"
	DirAccess.make_dir_absolute(blocker)
	print("  (the next error is a part of the test)")
	check(!SaveManager.save_game(), "a failed save is noticed")
	check(FileAccess.get_file_as_string(SaveManager.get_file_name(TEST_SLOT)) == old_save,
		"a failed save keeps the old one")
	DirAccess.remove_absolute(blocker)

	get_player().currency = 0
	var saved_position : Vector2 = get_player().global_position
	get_player().teleport(Vector2.ZERO)
	await SaveManager.load_game(TEST_SLOT)
	check(get_player().currency == 7, "loading brings the money back")
	check(get_player().global_position.distance_to(saved_position) < 30, "and the position")


func test_replacing_a_save() -> void:
	print("Title screen")
	var title : Node = TITLE_SCREEN.instantiate()
	add_child(title)
	title._show_new_game_menu()

	title.save_button_1.pressed.emit()
	check(title.save_button_1.text == "Erase Save 1?", "replacing a save asks first")
	check(SaveManager.can_load(0) && !SceneManager.is_transitioning, "and keeps it until then")

	title.save_button_2.grab_focus()
	check(title.slot_to_erase == -1, "choosing another button cancels it")
	title.queue_free()
	await wait(0.1)


func test_save_point() -> void:
	print("Save point")
	await go_to(MOB_ROOM_1)
	var save_point : SavePoint = find("SavePoint")
	await stand_in(save_point.area_2d)
	check(hint == "interact", "shows the button")

	await press("action")
	var menu : LoadoutMenu = get_loadout_menu()
	check(menu != null, "opens the menu")
	if(menu):
		menu.close()

	get_player().teleport(get_player().global_position + Vector2(900, -300))
	await wait(0.2)
	check(hint == "", "hides the button when the player leaves")


func get_loadout_menu() -> LoadoutMenu:
	for c in get_player().get_children():
		if(c is LoadoutMenu):
			return c

	return null


func test_switch() -> void:
	print("Switch")
	await go_to(TUTORIAL)
	for s in find_all("Switch"):
		if(s.trigger != Switch.Trigger.INTERACT):
			continue

		for ability in Player.ABILITIES:
			get_player().set(ability, true)

		await stand_in(s.area_2d)
		check(hint == "interact", "shows the button")
		await press("action")
		check(s.is_open && hint == "", "opens and hides the button")
		return


func test_abilities_and_rush() -> void:
	print("Enemy rush")
	await go_to(RUSH_PREPARE)
	var station : AbilityStation = find("AbilityStation")
	var had_ability : bool = get_player().get(station.ability)
	await stand_in(station)
	await press("action")
	check(get_player().get(station.ability) != had_ability, "a station switches its ability")
	await press("action")

	await go_to(RUSH_EASY)
	var rush : EnemyRush = find("EnemyRush")
	await stand_in(find("RushStart"))
	await press("action")
	await wait(4.5)
	check(rush.wave_number == 1 && !rush.enemies.is_empty(), "starts after the countdown")


func test_weapon_statue() -> void:
	print("Weapon statue")
	await go_to(RUSH_PREPARE)
	var statue : WeaponStatue = find("WeaponStatue")
	if(statue == null):
		return

	get_player().weapon_swap = true
	await stand_in(statue)
	await press("action")
	check(get_player().weapons.get_weapon(get_player().weapons.current_slot) == statue.weapon,
		"gives its weapon")


func test_loadout_sounds() -> void:
	print("Loadout menu")
	var menu : LoadoutMenu = LOADOUT_MENU.instantiate()
	get_player().add_child(menu)

	var silent : int = 0
	for button in menu.find_children("*", "Button", true, false):
		if(!button.pressed.is_connected(Audio.ui_select_change)):
			silent += 1

	check(silent == 0, "every button has a sound")
	menu.close()
	await wait(0.1)


func test_dummies() -> void:
	print("Test dummies")
	for path in DUMMIES:
		var dummy : BaseTestDummy = load(path).instantiate()
		get_tree().current_scene.add_child(dummy)
		dummy.damage_area.damage_taken.emit(get_player().attack_area)
		await wait(0.05)
		check(dummy.hit_fx.visible && dummy.body.rotation != 0, path.get_file() + " reacts to a hit")
		dummy.queue_free()


# An enemy in a pit can't be reached, so it has to count as defeated
func test_pits() -> void:
	print("Pits")
	await go_to(MOB_ROOM_1)
	var group : EnemyGroup = find("EnemyGroup")
	var left : int = group.enemies_left
	for c in group.get_children():
		if(c is Enemy):
			c.global_position = group.pits[0].global_position
			break

	await wait(0.2)
	check(group.enemies_left == left - 1, "count in an EnemyGroup")

	await go_to(MOB_ROOM_2)
	var rush : EnemyRush = find("EnemyRush")
	get_player().teleport(rush.spawn_points[0].global_position)
	rush._on_start_area_entered(get_player())
	await wait(6.0)
	for enemy in rush.enemies.duplicate():
		enemy.global_position = rush.pits[0].global_position

	await wait(3.0)
	check(rush.wave_number == 2, "count in an EnemyRush")


func test_test_tools() -> void:
	print("Test tools")
	var player : Player = get_player()
	SaveManager.persistent_data.erase("chosen_dash")
	SaveManager.persistent_data.erase("dash")
	player.dash = true

	PlayerHud.toggle_test_tools()
	check(player.test_tools.state_label.visible, "turning them on shows the state")
	PlayerHud.toggle_test_tools()
	check(!player.dash, "turning them off takes away what wasn't picked up")
	PlayerHud.toggle_test_tools()
	check(player.dash, "turning them on gives it back")

	# Back to how the game starts
	PlayerHud.test_tools = false
	PlayerHud.hide_test_abilities = false
	player.test_tools.update()


func test_death() -> void:
	print("Dying")
	await go_to(LEVEL_1)
	check(SaveManager.save_game(), "saves before it")
	get_player().set_physics_process(true)
	get_player().hp = 0
	await wait(4.0)
	check(PlayerHud.game_over.visible, "shows the game over screen")

	await SaveManager.load_game(TEST_SLOT)
	await wait(0.2)
	check(get_player().hp > 0 && get_player().current_state is not PlayerStateDeath, "loading revives the player")


func test_three_way_door() -> void:
	print("Three way door")
	await go_to(MOB_ROOM_4)
	var door : ThreeWayDoor = find("ThreeWayDoor")
	await stand_in(door.area_2d)
	await press("action")
	check(!SceneManager.is_transitioning, "stays shut")

	for challenge in ["reflect", "dash", "jump", "boss"]:
		SaveManager.finish_challenge(challenge)

	await press("action")
	await wait(2.0)
	check(SceneManager.current_scene_uid == ResourceUID.path_to_uid(LEVEL_1), "leads to level 1")
#endregion
