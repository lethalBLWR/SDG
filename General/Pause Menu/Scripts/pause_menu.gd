class_name PauseMenu extends CanvasLayer


#region / standard variables
var player_position : Vector2
#endregion


#region / on-ready variables
@onready var pause_screen: Control = %PauseScreen
@onready var system: Control = %System
@onready var map: Control = %Map
@onready var no_map_label: Label = %NoMapLabel

@onready var abilities_list: VBoxContainer = %AbilitiesList
@onready var test_tools_button: Button = %TestToolsButton
@onready var system_menu_button: Button = %SystemMenuButton
@onready var back_to_map_button: Button = %BackToMapButton
@onready var back_to_title_button: Button = %BackToTitleButton

@onready var time_label: Label = %TimeLabel
@onready var best_time_label: Label = %BestTimeLabel
@onready var coins_label: Label = %CoinsLabel
@onready var coins_left_label: Label = %CoinsLeftLabel

@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SFXSlider
@onready var ui_slider: HSlider = %UISlider
#endregion


func _ready() -> void:
	# Show map
	show_pause_screen()
	no_map_label.visible = !is_level_on_map()

	update_progress()

	system_menu_button.pressed.connect(show_system_menu)

	# Only for testing, so players never see it in an exported game
	test_tools_button.visible = OS.is_debug_build()
	test_tools_button.pressed.connect(_on_test_tools_pressed)
	update_test_tools_text()

	Audio.setup_button_audio(self)
	setup_system_menu()

	var player : Node2D = get_tree().get_first_node_in_group("Player")
	if(player):
		player_position = player.global_position

	pass


func _unhandled_input(event: InputEvent) -> void:
	if(event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		get_tree().paused = false
		queue_free()


func show_pause_screen() -> void:
	pause_screen.visible = true
	system.visible = false

	# Controllers need a selected button to start from
	system_menu_button.grab_focus()
	pass


# The timer and the red coins at the top. Neither can change while the game is paused
func update_progress() -> void:
	time_label.text = "Time  " + SaveManager.get_time_text(SaveManager.play_time)

	# Nothing to show until the tutorial has been finished once
	best_time_label.visible = SaveManager.best_time >= 0
	best_time_label.text = "Fastest  " + SaveManager.get_time_text(SaveManager.best_time)

	coins_label.text = "%d/%d" % [RedCoin.get_collected(), RedCoin.get_total()]

	if(RedCoin.get_left() > 0):
		coins_left_label.text = "%d left" % RedCoin.get_left()
	else:
		coins_left_label.text = "All found!"


# Some levels, like the tutorial rooms, have no box on the map
func is_level_on_map() -> bool:
	for c in map.get_children():
		if(c is MapNode && c.linked_scene == SceneManager.current_scene_uid):
			return true

	return false


func show_system_menu() -> void:
	pause_screen.visible = false
	system.visible = true
	back_to_map_button.grab_focus()
	pass


func setup_system_menu() -> void:
	music_slider.value = AudioServer.get_bus_volume_linear(2)
	sfx_slider.value = AudioServer.get_bus_volume_linear(3)
	ui_slider.value = AudioServer.get_bus_volume_linear(4)

	music_slider.value_changed.connect(_on_music_slider_changed)
	sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	ui_slider.value_changed.connect(_on_ui_slider_changed)

	back_to_title_button.pressed.connect(_on_back_to_title_pressed)
	back_to_map_button.pressed.connect(show_pause_screen)


func _on_test_tools_pressed() -> void:
	PlayerHud.toggle_test_tools()
	update_test_tools_text()
	abilities_list.update_list()


func update_test_tools_text() -> void:
	if(PlayerHud.test_tools):
		test_tools_button.text = "Test Tools: On"
	else:
		test_tools_button.text = "Test Tools: Off"


func _on_back_to_title_pressed() -> void:
	# Hide the menu and stop it from handling "pause" during the fade
	visible = false
	set_process_unhandled_input(false)

	# Free the player only once the fade has covered the screen.
	# scene_entered fires right after the fade-in, before the scene swaps.
	SceneManager.scene_entered.connect(_on_title_scene_entered, CONNECT_ONE_SHOT)
	SceneManager.transition_scene("res://TitleScreen/TitleScreen.tscn", "", Vector2.ZERO, "up")


func _on_title_scene_entered(_uid : String) -> void:
	# This frees the player, and this menu along with it (it's the player's child)
	Messages.back_to_title_screen.emit()
	pass


func _on_music_slider_changed(v : float) -> void:
	AudioServer.set_bus_volume_linear(2, v)
	SaveManager.save_configuration()


func _on_sfx_slider_changed(v : float) -> void:
	AudioServer.set_bus_volume_linear(3, v)
	SaveManager.save_configuration()
	Audio.play_spatial_sound(Audio.ui_focus_audio, player_position)


func _on_ui_slider_changed(v : float) -> void:
	AudioServer.set_bus_volume_linear(4, v)
	SaveManager.save_configuration()
	Audio.ui_focus_change()
