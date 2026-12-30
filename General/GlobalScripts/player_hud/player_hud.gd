extends CanvasLayer


#region / constant variables
const SCREEN_FADE_TIME : float = 3.0
const BUTTON_FADE_TIME : float = 1.0

# How long the sand and ephemera bars take to reach a new amount
const RESOURCE_FILL_TIME : float = 0.15

# The bar of the weapon that isn't in hand is dimmed to this
const UNUSED_COLOR : Color = Color(1, 1, 1, 0.45)

# Border around a bar while a spell is using it
const LOCKED_BORDER : Color = Color.WHITE
# How long the crimson thorns take to grow over the bar, and to pull back again
const THORNS_TIME : float = 0.35

const NORMAL_BORDER : Color = Color("#2A2430")
#endregion


#region / standard variables
var game_over_tween : Tween
var sand_tween : Tween
var ephemera_tween : Tween
var thorns_tween : Tween

# Turned on and off with a button in the pause menu. Off hides everything that is only for
# testing. Always starts on, and does nothing in an exported game
var test_tools : bool = true
#endregion


#region / on-ready variables
@onready var hp_margins: MarginContainer = %HpMargins
@onready var hp_bar: TextureProgressBar = %HpBar

@onready var sand_label: Label = %SandLabel
@onready var sand_bar: ProgressBar = %SandBar
@onready var sand_spell: Label = %SandSpell
# Cuts off the thorns at its right edge, so changing its width makes them grow
@onready var thorns_clip: Control = %ThornsClip
@onready var thorns: TextureRect = %Thorns
@onready var ephemera_label: Label = %EphemeraLabel
@onready var ephemera_bar: ProgressBar = %EphemeraBar
@onready var ephemera_spell: Label = %EphemeraSpell

@onready var game_over: Control = %GameOver
@onready var load_button: Button = %LoadButton
@onready var quit_button: Button = %QuitButton

@onready var debug_buttons: Array[Button] = [$TestDust, $TestParticle, $ToggleDoubleJump]
#endregion


func _ready() -> void:
	Messages.player_health_changed.connect(update_health_bar)
	Messages.player_sand_changed.connect(update_sand_bar)
	Messages.player_ephemera_changed.connect(update_ephemera_bar)
	Messages.player_weapon_swapped.connect(update_weapon)
	Messages.player_spell_swapped.connect(update_spell)
	Messages.player_debuff_changed.connect(update_debuff)

	thorns_clip.size.x = 0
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
		b.visible = value && has_test_tools()


func has_test_tools() -> bool:
	return test_tools && OS.is_debug_build()


# Also takes away the abilities the player never picked up, or gives them back
func toggle_test_tools() -> void:
	test_tools = !test_tools
	_show_debug_buttons(true)

	var player : Player = get_tree().get_first_node_in_group("Player")
	if(player):
		player.update_test_tools()


# No health bar or test buttons on the title screen
func _update_visibility(scene_uid : String) -> void:
	visible = scene_uid != ResourceUID.path_to_uid(SaveManager.TITLE_SCREEN_PATH)


func update_health_bar(hp : float, max_hp : float) -> void:
	var value : float = (hp / max_hp) * 100
	hp_bar.value = value
	hp_margins.size.x = max_hp + 22


func update_sand_bar(sand : float, max_sand : float, locked : bool) -> void:
	sand_tween = fill_bar(sand_bar, sand_tween, sand, max_sand)
	set_bar_locked(sand_bar, locked)


func update_ephemera_bar(ephemera : float, max_ephemera : float, locked : bool) -> void:
	ephemera_tween = fill_bar(ephemera_bar, ephemera_tween, ephemera, max_ephemera)
	set_bar_locked(ephemera_bar, locked)


# Slides the bar to its new amount. Returns the tween, so the next change can stop it
func fill_bar(bar : ProgressBar, old_tween : Tween, amount : float, max_amount : float) -> Tween:
	if(old_tween):
		old_tween.kill()

	bar.max_value = max_amount

	var tween : Tween = create_tween()
	tween.tween_property(bar, "value", amount, RESOURCE_FILL_TIME)
	return tween


func set_bar_locked(bar : ProgressBar, locked : bool) -> void:
	var background : StyleBoxFlat = bar.get_theme_stylebox("background")
	background.border_color = LOCKED_BORDER if locked else NORMAL_BORDER


# The bar that the weapon in hand fills is bright, the other one is dimmed
func update_weapon(slot : PlayerWeapons.Slot) -> void:
	var uses_sand : bool = slot == PlayerWeapons.Slot.SAND
	var sand_color : Color = Color.WHITE if uses_sand else UNUSED_COLOR
	var ephemera_color : Color = UNUSED_COLOR if uses_sand else Color.WHITE

	sand_label.modulate = sand_color
	sand_bar.modulate = sand_color
	ephemera_label.modulate = ephemera_color
	ephemera_bar.modulate = ephemera_color


# The name of the selected spell, next to the bar that pays for it
func update_spell(spell : SpellData) -> void:
	sand_spell.text = spell.spell_name if spell.sand_cost > 0 else ""
	ephemera_spell.text = spell.spell_name if spell.ephemera_cost > 0 else ""


func update_debuff(type : PlayerDebuffs.Type, is_active : bool) -> void:
	if(type != PlayerDebuffs.Type.CRIMSON):
		return

	if(thorns_tween):
		thorns_tween.kill()

	var width : float = thorns.size.x if is_active else 0.0
	thorns_tween = create_tween()
	thorns_tween.tween_property(thorns_clip, "size:x", width, THORNS_TIME)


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
