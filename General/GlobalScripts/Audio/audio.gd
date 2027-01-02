extends Node

enum REVERB_TYPE {NONE, SMALL, MEDIUM, LARGE}


signal player_made_sound(pos : Vector2, volume : float)
#region / export variables
@export var ui_focus_audio : AudioStream
@export var ui_select_audio : AudioStream
@export var ui_cancel_audio : AudioStream
@export var ui_success_audio : AudioStream
@export var ui_error_audio : AudioStream
#endregion


#region / standard variables
var current_track : int = 0
var music_tweens : Array[Tween]
var ui_audio_player : AudioStreamPlaybackPolyphonic
var audio_pool : Array[AudioStreamPlayer2D]
var audio_index : int = 0

#endregion


#region / on-ready variables
@onready var music_1: AudioStreamPlayer = %Music
@onready var music_2: AudioStreamPlayer = %Music2
@onready var ui: AudioStreamPlayer = %UI
@onready var total_audio_players: int = 32
#endregion


func _ready() -> void:
	ui.play()
	ui_audio_player = ui.get_stream_playback()
	for i in total_audio_players:
		var audio_player : AudioStreamPlayer2D = AudioStreamPlayer2D.new()
		add_child(audio_player)
		audio_player.bus = ("SFX")
		audio_pool.append(audio_player)


func play_music(audio : AudioStream) -> void:
	if(audio == null):
		push_warning("play_music called with no track")
		return

	var current_player : AudioStreamPlayer = get_music_player(current_track)
	if(current_player.stream == audio):
		return

	var next_track : int = wrapi(current_track + 1, 0, 2)
	var next_player : AudioStreamPlayer = get_music_player(next_track)

	next_player.stream = audio
	next_player.volume_linear = 0.0
	next_player.play()

	for t in music_tweens:
		t.kill()

	music_tweens.clear()

	fade_track_out(current_player)
	fade_track_in(next_player)

	current_track = next_track


# Fades out the current track and leaves nothing playing
func stop_music() -> void:
	for t in music_tweens:
		t.kill()

	music_tweens.clear()

	fade_track_out(get_music_player(current_track))

	# Switch to the other player and empty it, so play_music() can start the
	# same track again after a reload
	current_track = wrapi(current_track + 1, 0, 2)
	var next_player : AudioStreamPlayer = get_music_player(current_track)
	next_player.stop()
	next_player.stream = null


func get_music_player(i : int) -> AudioStreamPlayer:
	if(i == 0):
		return music_1
	else:
		return music_2


func fade_track_out(player : AudioStreamPlayer):
	var tween : Tween = create_tween()
	music_tweens.append(tween)
	tween.tween_property(player,"volume_linear",0, 1.5)
	tween.tween_callback(player.stop)


func fade_track_in(player : AudioStreamPlayer):
	var tween : Tween = create_tween()
	music_tweens.append(tween)
	tween.tween_property(player,"volume_linear",1.0, 1.0)


func play_ui_audio(audio : AudioStream) -> void:
	if(ui_audio_player):
		ui_audio_player.play_stream(audio)


func play_spatial_sound(
	audio : AudioStream,
	pos : Vector2,
	ignore_pool : bool = false,
	was_player : bool = false,
	volume : float = 0.5
	) -> void:

	if(ignore_pool):
		var ap : AudioStreamPlayer2D = AudioStreamPlayer2D.new()
		add_child(ap)

		ap.bus = ("SFX")
		ap.global_position = pos
		ap.stream = audio

		ap.finished.connect(ap.queue_free)
		ap.play()
	else:
		var ap : AudioStreamPlayer2D = audio_pool[audio_index]
		ap.global_position = pos
		ap.stream = audio
		ap.play()

		# The next sound uses the next player, and after the last one it starts over at 0.
		# These players are reused, so they never get deleted
		audio_index = wrapi(audio_index + 1, 0, audio_pool.size())
	if(was_player):
		player_made_sound.emit(pos, volume)


func set_reverb(type : REVERB_TYPE) -> void:
	var reverb_fx : AudioEffectReverb = AudioServer.get_bus_effect(1,0)
	if(!reverb_fx):
		return

	AudioServer.set_bus_effect_enabled(1, 0, false)

	match type:
		REVERB_TYPE.NONE:
			AudioServer.set_bus_effect_enabled(1,0,false)
		REVERB_TYPE.SMALL:
			reverb_fx.room_size = 0.2
			AudioServer.set_bus_effect_enabled(1, 0, true)
		REVERB_TYPE.MEDIUM:
			reverb_fx.room_size = 0.5
			AudioServer.set_bus_effect_enabled(1, 0, true)
		REVERB_TYPE.LARGE:
			reverb_fx.room_size = 0.8
			AudioServer.set_bus_effect_enabled(1, 0, true)


#region // UI functions
func ui_focus_change() -> void:
	play_ui_audio(ui_focus_audio)


func ui_select_change() -> void:
	play_ui_audio(ui_select_audio)


func ui_cancel() -> void:
	play_ui_audio(ui_cancel_audio)


func ui_success() -> void:
	play_ui_audio(ui_success_audio)


func ui_error() -> void:
	play_ui_audio(ui_error_audio)

#endregion


func setup_button_audio(node : Node) -> void:
	# false = also finds buttons that were made by code, like the runes in the save point's menu
	for c in node.find_children("*", "Button", true, false):
		c.pressed.connect(ui_select_change)
		c.focus_entered.connect(ui_focus_change)
