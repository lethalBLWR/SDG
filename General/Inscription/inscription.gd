class_name Inscription extends Area2D
# Text that appears line by line while the player stands close, like the words on a statue.
#
# Put a | in the text to stop time there, like "he stopped time| itself." The letters slow
# down until they reach it, while the fires freeze, the music dies and the level goes dark.
# Then even the player can't move for a moment. They are let go once that line is finished,
# but the room stays frozen until they walk away.
#
# Resize the CollisionShape2D to change how close they have to be


#region / constant variables
const TITLE_FADE_TIME : float = 1.2
const FADE_OUT_TIME : float = 0.4

const LETTERS_PER_SECOND : float = 20.0

# How long it stays quiet before each line
const LINE_PAUSE : float = 0.7

# Where time stops in the text. Never shown to the player
const STOP_MARK : String = "|"

# How long the letters and the room take to slow down to nothing
const SLOW_DOWN_TIME : float = 2.6

# The silence after that, and how slow the rest of the line is
const STOPPED_PAUSE : float = 1.8
const STOPPED_LETTERS_PER_SECOND : float = 9.0

# From the last letter of that line until the player can move again
const RELEASE_PAUSE : float = 0.5

const RESUME_TIME : float = 0.8

# What the rest of the level is dimmed to while time is stopped
const STOPPED_COLOR : Color = Color(0.3, 0.36, 0.5)

# The music can't be slowed down to 0, so it is paused once it gets this slow
const SLOWEST_MUSIC : float = 0.05
#endregion


#region / export variables
@export var title : String = ""

# Every line in this box is shown on its own, one after the other. | stops time
@export_multiline var text : String = ""
#endregion


#region / standard variables
var words_tween : Tween
var time_tween : Tween

# 0 = normal, 1 = time is stopped. Everything that freezes follows this number
var stopped_amount : float = 0.0 :
	set(value):
		stopped_amount = value
		_update_frozen_things()

# Collected once, when time stops for the first time
var animations : Array[AnimatedSprite2D] = []
var particles : Array[GPUParticles2D] = []
var dimmed : Array[CanvasItem] = []
var normal_colors : Array[Color] = []

var music : AudioStreamPlayer

# The player while they can't move. Only happens once per visit, so reading it again
# doesn't hold them up
var frozen_player : Player = null
var was_player_frozen : bool = false
#endregion


#region / on-ready variables
@onready var words: Control = $Words
@onready var title_label: Label = $Words/TitleLabel
@onready var text_label: Label = $Words/TextLabel
#endregion


func _ready() -> void:
	title_label.text = title
	text_label.text = text.replace(STOP_MARK, "")
	words.modulate.a = 0.0

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


# The music and the player go on to the next level, so never leave them frozen
func _exit_tree() -> void:
	_set_player_frozen(false)

	if(stopped_amount > 0):
		stopped_amount = 0.0


func _on_body_entered(body : Node2D) -> void:
	if(body is not Player):
		return

	if(words_tween):
		words_tween.kill()

	text_label.visible_characters = 0
	words_tween = create_tween()
	words_tween.tween_property(words, "modulate:a", 1.0, TITLE_FADE_TIME)

	var lines : PackedStringArray = text.split("\n")
	var letters : int = 0

	for line in lines:
		words_tween.tween_interval(LINE_PAUSE)

		# Everything before the mark is typed slower and slower until time stops
		var parts : PackedStringArray = line.split(STOP_MARK, true, 1)
		if(parts.size() == 1):
			letters = _type(line, letters, LETTERS_PER_SECOND)
		else:
			letters = _type_and_stop_time(parts[0], letters)
			letters = _type(parts[1], letters, STOPPED_LETTERS_PER_SECOND)

			words_tween.tween_interval(RELEASE_PAUSE)
			words_tween.tween_callback(_set_player_frozen.bind(false))

		# Label counts the line break as a letter too
		letters += 1


# Both of these return how many letters are visible once they are done
func _type(part : String, letters : int, speed : float) -> int:
	letters += part.length()
	words_tween.tween_property(text_label, "visible_characters", letters, part.length() / speed)
	return letters


func _type_and_stop_time(part : String, letters : int) -> int:
	letters += part.length()

	# EASE_OUT starts fast and ends slow, so the letters run out of time with the room
	words_tween.tween_callback(_find_frozen_things)
	words_tween.tween_property(text_label, "visible_characters", letters, SLOW_DOWN_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	words_tween.parallel().tween_property(self, "stopped_amount", 1.0, SLOW_DOWN_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	words_tween.tween_callback(_set_player_frozen.bind(true))
	words_tween.tween_interval(STOPPED_PAUSE)
	return letters


func _on_body_exited(body : Node2D) -> void:
	# Removing the level also counts as leaving
	if(body is not Player || !is_inside_tree()):
		return

	if(words_tween):
		words_tween.kill()

	words_tween = create_tween()
	words_tween.tween_property(words, "modulate:a", 0.0, FADE_OUT_TIME)

	if(stopped_amount > 0):
		_resume_time()


#region // Stopping time
func _resume_time() -> void:
	if(time_tween):
		time_tween.kill()

	time_tween = create_tween()
	time_tween.tween_property(self, "stopped_amount", 0.0, RESUME_TIME)


# Turns the whole player off: movement, buttons and animations. They even hang in the air
func _set_player_frozen(value : bool) -> void:
	if(!value):
		if(is_instance_valid(frozen_player)):
			frozen_player.process_mode = Node.PROCESS_MODE_INHERIT
			frozen_player.disable_mode = CollisionObject2D.DISABLE_MODE_REMOVE

		frozen_player = null
		return

	if(was_player_frozen):
		return

	was_player_frozen = true
	frozen_player = get_tree().get_first_node_in_group("Player")

	# Without this the player would count as gone, and the words would fade away
	frozen_player.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	frozen_player.process_mode = Node.PROCESS_MODE_DISABLED


# Everything in the level. The player isn't a part of it, see _set_player_frozen()
func _find_frozen_things() -> void:
	# Still speeding up again from the last time
	if(time_tween):
		time_tween.kill()

	music = Audio.get_music_player(Audio.current_track)
	if(!dimmed.is_empty()):
		return

	for node in owner.find_children("*", "AnimatedSprite2D", true, false):
		animations.append(node)

	for node in owner.find_children("*", "GPUParticles2D", true, false):
		particles.append(node)

	for node in owner.get_children():
		# Whatever this is a part of (the statue) stays bright
		if(node is CanvasItem && node != self && !node.is_ancestor_of(self)):
			dimmed.append(node)
			normal_colors.append(node.modulate)


func _update_frozen_things() -> void:
	for animation in animations:
		if(is_instance_valid(animation)):
			animation.speed_scale = 1.0 - stopped_amount

	for particle in particles:
		if(is_instance_valid(particle)):
			particle.speed_scale = 1.0 - stopped_amount

	for i in dimmed.size():
		if(is_instance_valid(dimmed[i])):
			dimmed[i].modulate = normal_colors[i].lerp(normal_colors[i] * STOPPED_COLOR, stopped_amount)

	if(music):
		music.pitch_scale = maxf(1.0 - stopped_amount, SLOWEST_MUSIC)
		music.stream_paused = stopped_amount >= 1.0
#endregion
