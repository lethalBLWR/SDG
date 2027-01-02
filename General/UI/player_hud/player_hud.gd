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

# The timer turns gold once it has stopped
const FINISHED_COLOR : Color = Color("#FFD27A")

# How long the "Tutorial Complete" text stays, and how long it takes to fade
const BANNER_TIME : float = 6.0
const BANNER_FADE_TIME : float = 0.5

const NORMAL_BORDER : Color = Color("#2A2430")
#endregion


#region / standard variables
var game_over_tween : Tween
var sand_tween : Tween
var ephemera_tween : Tween
var thorns_tween : Tween
var banner_tween : Tween

# Turned on and off with a button in the pause menu. Off hides everything that is only for
# testing. Always starts off, and does nothing in an exported game
var test_tools : bool = false

# True once the test tools were turned off by hand. Only then are the abilities the player
# never picked up taken away, so a level can still be tested with the ones it starts with
var hide_test_abilities : bool = false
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

@onready var timer_label: Label = %TimerLabel
@onready var coin_label: Label = %CoinLabel
@onready var currency_label: Label = %CurrencyLabel

@onready var finish_banner: VBoxContainer = %FinishBanner
@onready var finish_time_label: Label = %FinishTimeLabel
@onready var best_time_label: Label = %BestTimeLabel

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
	Messages.red_coins_changed.connect(update_red_coins)
	Messages.player_currency_changed.connect(update_currency)
	Messages.tutorial_finished.connect(_on_tutorial_finished)
	SceneManager.load_scene_started.connect(hide_finish_banner)

	thorns_clip.size.x = 0
	game_over.visible = false
	load_button.pressed.connect(_on_load_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	SceneManager.scene_entered.connect(clear_game_over)
	SceneManager.scene_entered.connect(_update_visibility)

	# The first level that is run doesn't have a new_scene_ready
	SceneManager.new_scene_ready.connect(_update_tile_overlays.unbind(2))
	SceneManager.load_scene_finished.connect(_update_tile_overlays)

	_show_debug_buttons(true)


func _process(_delta : float) -> void:
	timer_label.text = SaveManager.get_time_text(SaveManager.play_time)

	# It is paused in the enemy rush, which shows its own timer
	timer_label.visible = !RushRun.is_visiting()

	if(SaveManager.is_tutorial_finished):
		timer_label.modulate = FINISHED_COLOR
	else:
		timer_label.modulate = Color.WHITE


func _on_tutorial_finished(best_time : float, is_record : bool, is_full_run : bool) -> void:
	finish_time_label.text = "Your time  " + SaveManager.get_time_text(SaveManager.play_time)

	if(!is_full_run):
		best_time_label.text = "Start a new game to set a fastest time"
	elif(is_record):
		best_time_label.text = "New fastest time!"
	else:
		best_time_label.text = "Fastest time  " + SaveManager.get_time_text(best_time)

	# This is emitted while leaving the last room, so wait until the next level is visible
	await SceneManager.load_scene_finished
	show_finish_banner()


func show_finish_banner() -> void:
	finish_banner.modulate.a = 0
	finish_banner.visible = true

	banner_tween = create_tween()
	banner_tween.tween_property(finish_banner, "modulate:a", 1.0, BANNER_FADE_TIME)
	banner_tween.tween_interval(BANNER_TIME)
	banner_tween.tween_property(finish_banner, "modulate:a", 0.0, BANNER_FADE_TIME)
	banner_tween.tween_callback(finish_banner.hide)


# Leaving the level early takes the text away too
func hide_finish_banner() -> void:
	if(banner_tween):
		banner_tween.kill()

	finish_banner.visible = false


# Counting the coins has to look through every level the first time. Waiting until the HUD is
# used keeps the title screen fast, and then it happens while the screen is black
func update_red_coins() -> void:
	if(!visible):
		return

	coin_label.text = "%d/%d" % [RedCoin.get_collected(), RedCoin.get_total()]


func update_currency(amount : int) -> void:
	currency_label.text = str(amount)


# Only for testing, so players never see them in an exported game
func _show_debug_buttons(value : bool) -> void:
	for b in debug_buttons:
		b.visible = value && has_test_tools()


func has_test_tools() -> bool:
	return test_tools && OS.is_debug_build()


# Also takes away the abilities the player never picked up, or gives them back
func toggle_test_tools() -> void:
	test_tools = !test_tools
	hide_test_abilities = !test_tools
	_show_debug_buttons(true)
	_update_tile_overlays()

	var player : Player = get_tree().get_first_node_in_group("Player")
	if(player):
		player.test_tools.update()


# The tile layers are set to "Force Show" their collision, which also tints them blue in the
# game. Hides that while the test tools are off. The levels themselves are never changed
func _update_tile_overlays() -> void:
	var level : Node = get_tree().current_scene
	if(level == null):
		return

	for tile_layer in level.find_children("*", "TileMapLayer", true, false):
		if(!tile_layer.has_meta("editor_collision_mode")):
			tile_layer.set_meta("editor_collision_mode", tile_layer.collision_visibility_mode)

		if(has_test_tools()):
			tile_layer.collision_visibility_mode = tile_layer.get_meta("editor_collision_mode")
		else:
			# Default still shows it with Debug > Visible Collision Shapes
			tile_layer.collision_visibility_mode = TileMapLayer.DEBUG_VISIBILITY_MODE_DEFAULT


# No health bar or test buttons on the title screen
func _update_visibility(scene_uid : String) -> void:
	visible = scene_uid != ResourceUID.path_to_uid(SaveManager.TITLE_SCREEN_PATH)
	update_red_coins()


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

	if(locked):
		background.border_color = LOCKED_BORDER
	else:
		background.border_color = NORMAL_BORDER


# The bar that the weapon in hand fills is bright, the other one is dimmed
func update_weapon(slot : PlayerWeapons.Slot) -> void:
	var sand_color : Color = UNUSED_COLOR
	var ephemera_color : Color = UNUSED_COLOR

	if(slot == PlayerWeapons.Slot.SAND):
		sand_color = Color.WHITE
	else:
		ephemera_color = Color.WHITE

	sand_label.modulate = sand_color
	sand_bar.modulate = sand_color
	ephemera_label.modulate = ephemera_color
	ephemera_bar.modulate = ephemera_color


# The name of the selected spell, next to the bar that pays for it
func update_spell(spell : SpellData) -> void:
	sand_spell.text = ""
	ephemera_spell.text = ""

	if(spell.sand_cost > 0):
		sand_spell.text = spell.spell_name

	if(spell.ephemera_cost > 0):
		ephemera_spell.text = spell.spell_name


func update_debuff(type : PlayerDebuffs.Type, is_active : bool) -> void:
	if(type != PlayerDebuffs.Type.CRIMSON):
		return

	if(thorns_tween):
		thorns_tween.kill()

	var width : float = 0.0
	if(is_active):
		width = thorns.size.x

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


func _show_game_over_buttons() -> void:
	load_button.visible = true
	quit_button.visible = true

	if(load_button.disabled):
		quit_button.grab_focus()
	else:
		load_button.grab_focus()


# Runs on every scene change (connected in _ready), while the fade covers the screen
func clear_game_over(_scene_uid : String) -> void:
	if(game_over_tween):
		game_over_tween.kill()
	game_over.visible = false
	_show_debug_buttons(true)


func _on_load_pressed() -> void:
	SaveManager.load_game(SaveManager.current_slot)


func _on_quit_pressed() -> void:
	if(SceneManager.is_transitioning):
		return

	# Same as the pause menu: free the player once the fade covers the screen
	SceneManager.scene_entered.connect(_on_title_scene_entered, CONNECT_ONE_SHOT)
	SceneManager.transition_scene("res://TitleScreen/TitleScreen.tscn", "", Vector2.ZERO, "up")


func _on_title_scene_entered(_scene_uid : String) -> void:
	Messages.back_to_title_screen.emit()
