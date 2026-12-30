class_name Inscription extends Area2D
# Text that appears line by line while the player stands close, like the words on a statue.
# It can also stop time in the level: fires freeze, the music winds down and everything
# except the statue and the player goes dark. Time goes on when the player walks away.
# Resize the CollisionShape2D to change how close they have to be


#region / constant variables
const TITLE_FADE_TIME : float = 1.2
const FADE_OUT_TIME : float = 0.4

const LETTERS_PER_SECOND : float = 20.0

# How long it stays quiet before each line, and after the line that stops time
const LINE_PAUSE : float = 0.7
const STOPPED_PAUSE : float = 1.4

const STOP_TIME : float = 1.1
const RESUME_TIME : float = 0.8

# What the rest of the level is dimmed to while time is stopped
const STOPPED_COLOR : Color = Color(0.3, 0.36, 0.5)

# The music can't be slowed down to 0, so it is paused once it gets this slow
const SLOWEST_MUSIC : float = 0.05
#endregion


#region / export variables
@export var title : String = ""

# Every line in this box is shown on its own, one after the other
@export_multiline var text : String = ""

# Time stops right after this line. 1 = the first line, 0 = never
@export_range(0, 10) var stop_time_after_line : int = 0
#endregion


#region / standard variables
var words_tween : Tween
var time_tween : Tween

# 0 = normal, 1 = time is stopped. Everything that freezes follows this number
var stopped_amount : float = 0.0 :
	set(value):
		stopped_amount = value
		_update_frozen_things()

# Collected once, when the player gets close for the first time
var animations : Array[AnimatedSprite2D] = []
var particles : Array[GPUParticles2D] = []
var dimmed : Array[CanvasItem] = []
var normal_colors : Array[Color] = []

var music : AudioStreamPlayer
#endregion


#region / on-ready variables
@onready var words: Control = $Words
@onready var title_label: Label = $Words/TitleLabel
@onready var text_label: Label = $Words/TextLabel
#endregion


func _ready() -> void:
	title_label.text = title
	text_label.text = text
	words.modulate.a = 0.0

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


# The music keeps playing in the next level, so never leave it paused
func _exit_tree() -> void:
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

	for i in lines.size():
		letters += lines[i].length()
		words_tween.tween_interval(LINE_PAUSE)
		words_tween.tween_property(text_label, "visible_characters", letters,
			lines[i].length() / LETTERS_PER_SECOND)

		# Label counts the line break as a letter too
		letters += 1

		if(i + 1 == stop_time_after_line):
			words_tween.tween_callback(_change_time.bind(1.0, STOP_TIME))
			words_tween.tween_interval(STOPPED_PAUSE)


func _on_body_exited(body : Node2D) -> void:
	# Removing the level also counts as leaving
	if(body is not Player || !is_inside_tree()):
		return

	if(words_tween):
		words_tween.kill()

	words_tween = create_tween()
	words_tween.tween_property(words, "modulate:a", 0.0, FADE_OUT_TIME)

	if(stopped_amount > 0):
		_change_time(0.0, RESUME_TIME)


#region // Stopping time
func _change_time(amount : float, duration : float) -> void:
	if(dimmed.is_empty()):
		_find_frozen_things()

	if(amount > 0):
		music = Audio.get_music_player(Audio.current_track)

	if(time_tween):
		time_tween.kill()

	time_tween = create_tween()
	time_tween.tween_property(self, "stopped_amount", amount, duration)


# The player isn't part of the level, so they are the only one who can still move
func _find_frozen_things() -> void:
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
