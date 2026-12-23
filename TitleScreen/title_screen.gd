extends CanvasLayer


#region / on-ready variables
@onready var main_menu: VBoxContainer = %MainMenu
@onready var new_menu_button: Button = %NewMenuButton
@onready var load_menu_button: Button = %LoadMenuButton

@onready var new_game_menu: VBoxContainer = %NewGameMenu
@onready var save_button_1: Button = %SaveButton1
@onready var save_button_2: Button = %SaveButton2
@onready var save_button_3: Button = %SaveButton3

@onready var load_game_menu: VBoxContainer = %LoadGameMenu
@onready var load_button: Button = $LoadGameMenu/LoadButton
@onready var load_button_2: Button = $LoadGameMenu/LoadButton2
@onready var load_button_3: Button = $LoadGameMenu/LoadButton3

@onready var animation_player: AnimationPlayer = $MainMenu/Logo/AnimationPlayer
#endregion


func _ready() -> void:
	new_menu_button.pressed.connect(_show_new_game_menu)
	load_menu_button.pressed.connect(_show_load_game_menu)

	save_button_1.pressed.connect(_on_new_game_pressed.bind(0))
	save_button_2.pressed.connect(_on_new_game_pressed.bind(1))
	save_button_3.pressed.connect(_on_new_game_pressed.bind(2))

	load_button.pressed.connect(_on_load_game_pressed.bind(0))
	load_button_2.pressed.connect(_on_load_game_pressed.bind(1))
	load_button_3.pressed.connect(_on_load_game_pressed.bind(2))

	Audio.setup_button_audio(self)
	_show_main_menu()
	animation_player.animation_finished.connect(_on_animation_finished)
	pass


func _show_main_menu() -> void:
	main_menu.visible = true
	new_game_menu.visible = false
	load_game_menu.visible = false

	# Nothing to load yet, and the load menu would have no button to select
	load_menu_button.disabled = !_has_any_save()

	new_menu_button.grab_focus()


func _has_any_save() -> bool:
	for slot in SaveManager.SAVE_SLOTS.size():
		if(SaveManager.save_file_exists(slot)):
			return true

	return false


func _show_new_game_menu() -> void:
	main_menu.visible = false
	new_game_menu.visible = true
	load_game_menu.visible = false
	save_button_1.grab_focus()

	if(SaveManager.save_file_exists(0)):
		save_button_1.text = "Replace Save 1"

	if(SaveManager.save_file_exists(1)):
		save_button_2.text = "Replace Save 2"

	if(SaveManager.save_file_exists(2)):
		save_button_3.text = "Replace Save 3"

	pass


func _show_load_game_menu() -> void:
	main_menu.visible = false
	new_game_menu.visible = false
	load_game_menu.visible = true

	# Disable the LOAD buttons for empty slots (not the new game buttons)
	load_button.disabled = !SaveManager.save_file_exists(0)
	load_button_2.disabled = !SaveManager.save_file_exists(1)
	load_button_3.disabled = !SaveManager.save_file_exists(2)

	# Focus the first slot that can actually be loaded
	for b in [load_button, load_button_2, load_button_3]:
		if(!b.disabled):
			b.grab_focus()
			return

	pass


func _on_animation_finished(animation_name : String) -> void:
	if(animation_name == "start"):
		animation_player.play("loop")
	pass


func _unhandled_input(event: InputEvent) -> void:
	if(event.is_action_pressed("ui_cancel")):
		if(main_menu.visible == false):
			_show_main_menu()

	pass


func _on_new_game_pressed(current_save_slot : int) -> void:
	# _create_new_game_save() -> load_game() already starts the scene transition
	SaveManager._create_new_game_save(current_save_slot)


func _on_load_game_pressed(current_save_slot : int) -> void:
	SaveManager.load_game(current_save_slot)
	pass
