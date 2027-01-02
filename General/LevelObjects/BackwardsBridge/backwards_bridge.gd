@icon("res://Assets/icons/backwards_bridge.svg")
class_name BackwardsBridge extends Node2D
# Joins two levels that sit on top of each other. Until a Switch child (in either level) is
# used, or every red coin is found (see needs_all_coins), the "Hatch" tiles hide the hole. After that the hatch breaks open and the planks
# rebuild themselves backwards in time, in both levels.
#
# Needs:  a TileMapLayer called "Hatch", the tiles that cover the hole
#         a Node2D called "Planks", with one TileMapLayer of one way tiles for each plank
# A CoinSeal child is optional


#region / constant variables
const OPEN_AUDIO = preload("uid://ck8vs7npe77s6")
const REWIND_COLOR : Color = Color(0.35, 1.0, 0.85, 0.0)
const PLANK_TIME : float = 0.6
const HATCH_TIME : float = 0.5

# How long the player is in the level before the coins open it
const COINS_DELAY : float = 0.8
#endregion


#region / export variables
# The two levels have to use the same ID, because it is what gets saved
@export var bridge_id : String = "backwards_bridge"

# The exit inside the hole. Turned off while the hatch is closed
@export var transition : LevelTransition

# Upper level only: carries the player out of the hole until they are above the first
# plank, with this speed. 0 = off
@export_range(0.0, 1000.0, 10.0, "suffix:px/s") var lift_speed : float = 0.0

# Opens by itself when the player comes in with every red coin, or steps on the CoinSeal
@export var needs_all_coins : bool = false

@export var hatch_particles : HitParticleSettings
#endregion


#region / standard variables
var is_open : bool = false

# True from the moment every coin was found until the hatch breaks
var is_waiting : bool = false

# The player that is being carried up right now
var lifted_player : Player = null
#endregion


#region / on-ready variables
@onready var hatch: TileMapLayer = $Hatch
@onready var planks: Array[Node] = $Planks.get_children()
#endregion


func _ready() -> void:
	set_physics_process(false)
	SceneManager.new_scene_ready.connect(_on_new_scene_ready)

	for c in get_children():
		if(c is Switch):
			c.activated.connect(open)

	if(SaveManager.persistent_data.get(bridge_id, "") == "open"):
		# Opened earlier, so skip the animation
		is_open = true
		hatch.queue_free()

		for c in get_children():
			if(c is CoinSeal):
				c.queue_free()

		return

	if(needs_all_coins):
		SceneManager.load_scene_finished.connect(_check_coins)

		# For when the last coin is in the same level
		for c in get_children():
			if(c is CoinSeal):
				c.body_entered.connect(_on_seal_entered)

	_set_transition_enabled(false)
	for plank in planks:
		plank.visible = false
		plank.collision_enabled = false


func open() -> void:
	if(is_open):
		return

	is_open = true
	SaveManager.persistent_data[bridge_id] = "open"

	Audio.play_spatial_sound(OPEN_AUDIO, hatch.global_position)
	VisualEffects.camera_shake(8.0)
	_break_hatch()

	# One plank after the other, starting at the bottom
	for i in planks.size():
		_rewind_plank(planks[i], HATCH_TIME * 0.5 + i * PLANK_TIME * 0.5)

	_set_transition_enabled(true)


func _on_seal_entered(body : Node2D) -> void:
	if(body is Player):
		_check_coins()


func _check_coins() -> void:
	if(is_open || is_waiting || RedCoin.get_left() > 0):
		return

	is_waiting = true

	# Timers and tweens that belong to this node stop when the player leaves early
	var tween : Tween = create_tween()
	tween.tween_interval(COINS_DELAY)
	tween.tween_callback(_open_with_coins)


func _open_with_coins() -> void:
	for c in get_children():
		if(c is CoinSeal):
			await c.light_up()

	open()


func _break_hatch() -> void:
	hatch.collision_enabled = false

	var area : Rect2 = Rect2(hatch.get_used_rect())
	var tile_size : Vector2 = Vector2(hatch.tile_set.tile_size)

	for x in int(area.size.x):
		var tile : Vector2 = Vector2(area.position.x + x + 0.5, area.end.y - 0.5) * tile_size
		VisualEffects.hit_particles(hatch.to_global(tile), Vector2.DOWN, hatch_particles)

	var tween : Tween = create_tween()
	tween.tween_property(hatch, "modulate:a", 0.0, HATCH_TIME)
	tween.tween_callback(hatch.queue_free)


# Plays a falling plank in reverse: it lifts off the floor and turns back into place
func _rewind_plank(plank : TileMapLayer, delay : float) -> void:
	var end_position : Vector2 = plank.position
	var end_color : Color = plank.modulate

	plank.position += Vector2(randf_range(-50.0, 50.0), 140.0)
	plank.rotation = randf_range(0.5, 1.2) * [-1.0, 1.0].pick_random()
	plank.modulate = REWIND_COLOR
	plank.visible = true

	# Fast at first and slow at the end, the opposite of a real fall
	var tween : Tween = create_tween().set_parallel()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(plank, "position", end_position, PLANK_TIME).set_delay(delay)
	tween.tween_property(plank, "rotation", 0.0, PLANK_TIME).set_delay(delay)
	tween.tween_property(plank, "modulate", end_color, PLANK_TIME).set_delay(delay)

	# Only solid once it is in place, so it can't hit the player on the way
	tween.chain().tween_callback(plank.set.bind("collision_enabled", true))


# Deferred, because a switch can be hit in the middle of a collision
func _set_transition_enabled(value : bool) -> void:
	transition.get_node("Area2D/CollisionShape2D").set_deferred("disabled", !value)


#region // Lifting the player out of the hole
func _on_new_scene_ready(target_name : String, _offset : Vector2) -> void:
	if(lift_speed <= 0 || !is_open || target_name != transition.name):
		return

	lifted_player = get_tree().get_first_node_in_group("Player")
	set_physics_process(lifted_player != null)


# The game is paused during a level change, so this starts right after it. Set every frame,
# so letting go of jump can't drop the player back into the level below
func _physics_process(_delta : float) -> void:
	var landing : Vector2 = planks[0].global_position

	if(lifted_player.global_position.y > landing.y - 4.0):
		lifted_player.velocity.y = -lift_speed
		return

	# Where to come back to if they fall in a fire before touching the ground
	lifted_player.respawn_tracker.safe_position = landing
	lifted_player = null
	set_physics_process(false)
#endregion
