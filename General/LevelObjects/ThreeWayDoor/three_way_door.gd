class_name ThreeWayDoor extends Node2D
# The big door to level_1. Each finished challenge turns one of its three lights green, and
# it opens once all three are lit and the boss in front of it is beaten (see needs_boss). The player walks up to it and presses interact to go in


#region / constant variables
const LIGHT_AUDIO = preload("uid://g588udh57jly")
const OPEN_AUDIO = preload("uid://ck8vs7npe77s6")

const LIGHT_TIME : float = 0.7
const LIGHT_PAUSE : float = 0.5
const OPEN_TIME : float = 1.6

# The doors swing away from the player, so they end up this thin
const OPEN_WIDTH : float = 0.1

const ICON_DARK : Color = Color(0.3, 0.32, 0.38)
const ICON_LIT : Color = Color(0.85, 1.0, 0.6)
const LOCKED_COLOR : Color = Color(1.8, 1.8, 1.8)

# Remembers in the save which lights the player has already seen turn on
const SEEN_KEY : String = "door_light_"

# The challenge that an EnemyRush with a boss finishes
const BOSS : String = "boss"

# Lights turn on without a sound or a shake when the player is further away than this
const WATCH_DISTANCE : float = 1000.0
#endregion


#region / export variables
@export_file("*.tscn") var target_level : String = ""
@export var target_area_name : String = ""

# Going in stops the tutorial's timer
@export var finishes_tutorial : bool = false

# Stays shut until the boss is beaten, even with all three lights on
@export var needs_boss : bool = false
#endregion


#region / standard variables
var is_open : bool = false
var locked_tween : Tween
#endregion


#region / on-ready variables
# The names are the challenges, see Finishes Challenge in switch.gd
@onready var lights : Dictionary[String, Sprite2D] = {
	"reflect" : $LightReflect,
	"dash" : $LightDash,
	"jump" : $LightJump,
}
@onready var icons : Dictionary[String, Sprite2D] = {
	"reflect" : $IconReflect,
	"dash" : $IconDash,
	"jump" : $IconJump,
}

@onready var light_center: Sprite2D = $LightCenter
@onready var door_left: Sprite2D = $DoorLeft
@onready var door_right: Sprite2D = $DoorRight
@onready var area_2d: Area2D = $Area2D
#endregion


func _ready() -> void:
	light_center.modulate.a = 0.0
	for challenge in lights:
		_set_light(challenge, _was_seen(challenge))

	# Everything was seen before, so it was already open
	if(_get_lit_count() == lights.size() && (!needs_boss || _was_seen(BOSS))):
		is_open = true
		_show_open()

	area_2d.body_entered.connect(_on_player_entered)
	area_2d.body_exited.connect(_on_player_exited)
	SceneManager.load_scene_finished.connect(_light_new_ones)
	Messages.challenge_finished.connect(_on_challenge_finished)


# Finished in this level, like the boss
func _on_challenge_finished(_challenge : String) -> void:
	_light_new_ones()


# Lights the ones that were finished since the last visit, while the player is watching
func _light_new_ones() -> void:
	if(is_open):
		return

	var is_watching : bool = _is_player_watching()
	var tween : Tween = create_tween()

	for challenge in lights:
		if(_was_seen(challenge) || !SaveManager.is_challenge_done(challenge)):
			continue

		SaveManager.persistent_data[SEEN_KEY + challenge] = "lit"

		if(!is_watching):
			_set_light(challenge, true)
			continue

		tween.tween_interval(LIGHT_PAUSE)
		tween.tween_callback(_play_light_sound.bind(challenge))
		tween.tween_property(lights[challenge], "modulate:a", 1.0, LIGHT_TIME)
		tween.parallel().tween_property(icons[challenge], "modulate", ICON_LIT, LIGHT_TIME)

	if(_can_open()):
		# Right away, so leaving during the animation can't make it play twice
		is_open = true
		SaveManager.persistent_data[SEEN_KEY + BOSS] = "lit"

		tween.tween_interval(LIGHT_PAUSE)
		tween.tween_property(light_center, "modulate:a", 1.0, LIGHT_TIME)
		tween.tween_callback(_open)

	# An empty tween gives an error
	tween.tween_interval(0.01)


func _can_open() -> bool:
	if(needs_boss && !SaveManager.is_challenge_done(BOSS)):
		return false

	return _get_lit_count() == lights.size()


func _is_player_watching() -> bool:
	var player : Player = get_tree().get_first_node_in_group("Player")
	if(player == null):
		return false

	return player.global_position.distance_to(global_position) < WATCH_DISTANCE


func _play_light_sound(challenge : String) -> void:
	Audio.play_spatial_sound(LIGHT_AUDIO, lights[challenge].global_position)
	VisualEffects.camera_shake(4.0)


func _open() -> void:
	Audio.play_spatial_sound(OPEN_AUDIO, global_position)
	VisualEffects.camera_shake(10.0)

	var tween : Tween = create_tween().set_parallel()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	tween.tween_property(door_left, "scale:x", door_left.scale.x * OPEN_WIDTH, OPEN_TIME)
	tween.tween_property(door_right, "scale:x", door_right.scale.x * OPEN_WIDTH, OPEN_TIME)

	# The sigil breaks in two with the door, so it fades instead of floating in the air
	for part in _get_sigil():
		tween.tween_property(part, "modulate:a", 0.0, OPEN_TIME * 0.35)

	# The player may already be standing in front of it
	tween.chain().tween_callback(_update_hint)


func _show_open() -> void:
	door_left.scale.x *= OPEN_WIDTH
	door_right.scale.x *= OPEN_WIDTH

	for part in _get_sigil():
		part.modulate.a = 0.0


func _get_sigil() -> Array[Sprite2D]:
	var parts : Array[Sprite2D] = [light_center]
	parts.append_array(lights.values())
	parts.append_array(icons.values())
	return parts


func _set_light(challenge : String, is_lit : bool) -> void:
	if(is_lit):
		lights[challenge].modulate.a = 1.0
		icons[challenge].modulate = ICON_LIT
	else:
		lights[challenge].modulate.a = 0.0
		icons[challenge].modulate = ICON_DARK


func _was_seen(challenge : String) -> bool:
	return SaveManager.persistent_data.get(SEEN_KEY + challenge, "") == "lit"


func _get_lit_count() -> int:
	var amount : int = 0

	for challenge in lights:
		if(_was_seen(challenge)):
			amount += 1

	return amount


#region // Going in
func _on_player_entered(node : Node2D) -> void:
	if(node is not Player):
		return

	if(!Messages.player_interacted.is_connected(_on_player_interacted)):
		Messages.player_interacted.connect(_on_player_interacted)

	_update_hint()


func _on_player_exited(node : Node2D) -> void:
	if(node is not Player):
		return

	if(Messages.player_interacted.is_connected(_on_player_interacted)):
		Messages.player_interacted.disconnect(_on_player_interacted)
		Messages.input_hint_changed.emit("")


func _update_hint() -> void:
	if(Messages.player_interacted.is_connected(_on_player_interacted)):
		Messages.input_hint_changed.emit("interact")


func _on_player_interacted(_player : Player) -> void:
	if(SceneManager.is_transitioning):
		return

	if(!is_open):
		_show_missing()
		return

	if(finishes_tutorial):
		SaveManager.finish_tutorial()

	Messages.input_hint_changed.emit("")
	SceneManager.transition_scene(target_level, target_area_name, Vector2.ZERO, "up")


# Flashes the challenges that are still missing
func _show_missing() -> void:
	Audio.ui_error()

	if(locked_tween):
		locked_tween.kill()

	locked_tween = create_tween().set_parallel()
	for challenge in lights:
		if(!_was_seen(challenge)):
			icons[challenge].modulate = LOCKED_COLOR
			locked_tween.tween_property(icons[challenge], "modulate", ICON_DARK, LIGHT_TIME)

	# Only the boss is missing
	if(_get_lit_count() == lights.size()):
		light_center.modulate.a = 1.0
		locked_tween.tween_property(light_center, "modulate:a", 0.0, LIGHT_TIME)

	# An empty tween gives an error
	locked_tween.tween_interval(0.01)
#endregion
