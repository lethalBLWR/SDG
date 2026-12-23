@icon("res://Assets/icons/music_trigger.svg")

class_name MusicAutoTrigger extends Node


#region / export variables
@export var track : AudioStream
@export var reverb : Audio.REVERB_TYPE = Audio.REVERB_TYPE.NONE
#endregion


func _ready() -> void:
	Audio.play_music(track)
	Audio.set_reverb(reverb)
