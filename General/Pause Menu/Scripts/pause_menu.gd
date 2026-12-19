class_name PauseMenu extends CanvasLayer


#region /// on ready variables
@onready var pause_screen: Control = %PauseScreen
@onready var system: Control = %System


@onready var system_menu_button: Button = %SystemMenuButton
@onready var back_to_map_button: Button = %BackToMapButton
@onready var back_to_title_button: Button = %BackToTitleButton


@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SFXSlider
@onready var ui_slider: HSlider = %UISlider

#endregion

var player : Player


func _ready() -> void:
	# Show map 
	show_pause_screen()
	system_menu_button.pressed.connect(show_system_menu)
	setup_system_menu()
	pass
	
func _unhandled_input(event: InputEvent) -> void:
	
	if(event.is_action_pressed("pause")):
		# Unpause the game
		get_viewport().set_input_as_handled()
		get_tree().paused = false
		queue_free()
	
	if(pause_screen.visible == true):
		if(event.is_action_pressed("right") || event.is_action_pressed("down")):
			system_menu_button.grab_focus()
	pass
	
	
func show_pause_screen() -> void: 
	pause_screen.visible = true
	system.visible = false
	pass

func show_system_menu() -> void: 
	pause_screen.visible = false
	system.visible = true
	back_to_map_button.grab_focus()
	pass


func setup_system_menu() -> void: 
	
	back_to_title_button.pressed.connect(_on_back_to_title_pressed)
	back_to_map_button.pressed.connect(show_pause_screen)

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
	
	
	
	
	
	
	
