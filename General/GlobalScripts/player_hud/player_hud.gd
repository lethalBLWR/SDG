extends CanvasLayer


#region / constant variables
const SCREEN_FADE_TIME : float = 3.0
const BUTTON_FADE_TIME : float = 1.0
#endregion


#region / standard variables
var game_over_tween : Tween
#endregion


#region / on-ready variables
@onready var hp_margins: MarginContainer = %HpMargins
@onready var hp_bar: TextureProgressBar = %HpBar

@onready var game_over: Control = %GameOver
@onready var load_button: Button = %LoadButton
@onready var quit_button: Button = %QuitButton

@onready var debug_buttons: Array[Button] = [$TestDust, $TestParticle, $ToggleDoubleJump]
#endregion


func _ready() -> void:
	Messages.player_health_changed.connect(update_health_bar)

	game_over.visible = false
	load_button.pressed.connect(_on_load_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	SceneManager.scene_entered.connect(clear_game_over)
	SceneManager.scene_entered.connect(_update_visibility)

	_show_debug_buttons(true)
	pass


# Only for testing, so players never see them in an exported game
func _show_debug_buttons(value : bool) -> void:
	for b in debug_buttons:
		b.visible = value && OS.is_debug_build()


# No health bar or test buttons on the title screen
func _update_visibility(scene_uid : String) -> void:
	visible = scene_uid != ResourceUID.path_to_uid(SaveManager.TITLE_SCREEN_PATH)


func update_health_bar(hp : float, max_hp : float) -> void:
	var value : float = (hp / max_hp) * 100
	hp_bar.value = value
	hp_margins.size.x = max_hp + 22


func show_game_over() -> void:
	load_button.visible = false
	quit_button.visible = false
	load_button.modulate.a = 0
	quit_button.modulate.a = 0

	# Nothing to load if this slot was never saved, or is corrupt
	load_button.disabled = !SaveManager.can_load(SaveManager.current_slot)

	game_over.modulate.a = 0
	game_over.visible = true
	_show_debug_buttons(false)

	if(game_over_tween):
		game_over_tween.kill()

	# Each step waits for the one before it: screen, then buttons
	game_over_tween = create_tween()
	game_over_tween.tween_property(game_over, "modulate", Color.WHITE, SCREEN_FADE_TIME)
	game_over_tween.tween_callback(_show_game_over_buttons)
	game_over_tween.tween_property(load_button, "modulate:a", 1.0, BUTTON_FADE_TIME)

	# parallel() makes this one run together with the load button's fade
	game_over_tween.parallel().tween_property(quit_button, "modulate:a", 1.0, BUTTON_FADE_TIME)
	pass


func _show_game_over_buttons() -> void:
	load_button.visible = true
	quit_button.visible = true

	if(load_button.disabled):
		quit_button.grab_focus()
	else:
		load_button.grab_focus()

	pass


# Runs on every scene change (connected in _ready), while the fade covers the screen
func clear_game_over(_scene_uid : String) -> void:
	if(game_over_tween):
		game_over_tween.kill()
	game_over.visible = false
	_show_debug_buttons(true)
	pass


func _on_load_pressed() -> void:
	SaveManager.load_game(SaveManager.current_slot)
	pass


func _on_quit_pressed() -> void:
	if(SceneManager.is_transitioning):
		return

	# Same as the pause menu: free the player once the fade covers the screen
	SceneManager.scene_entered.connect(_on_title_scene_entered, CONNECT_ONE_SHOT)
	SceneManager.transition_scene("res://TitleScreen/TitleScreen.tscn", "", Vector2.ZERO, "up")
	pass


func _on_title_scene_entered(_scene_uid : String) -> void:
	Messages.back_to_title_screen.emit()
	pass
