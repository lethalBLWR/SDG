@icon("res://Assets/icons/save_point.svg")
class_name SavePoint extends Node2D


#region / constant variables
const SAVE_SOUND_START : float = 0.56   # seconds into the clip to start
const SAVE_SOUND_END   : float = 1.2    # seconds into the clip to stop

const SAVED_TEXT : String = "Game Saved"
const FAILED_TEXT : String = "Saving failed,\nplease try again"
const FAILED_COLOR : Color = Color("#FF7A6B")
#endregion


#region / standard variables
# Stops the save sound at SAVE_SOUND_END
var save_sound_timer : Timer = Timer.new()
#endregion


#region / on-ready variables
@onready var area_2d: Area2D = %Area2D
@onready var animation_player: AnimationPlayer = $Node2D/AnimationPlayer
@onready var save_label: Label = $Node2D/Label

@onready var save_audio: AudioStreamPlayer2D = $SaveAudio
#endregion


func _ready() -> void:
	area_2d.body_entered.connect(_on_player_entered)
	area_2d.body_exited.connect(_on_player_exited)
	save_audio.volume_linear = 0.5

	save_sound_timer.one_shot = true
	save_sound_timer.timeout.connect(save_audio.stop)
	add_child(save_sound_timer)


func _on_player_entered(node: Node2D) -> void:
	if(node is not Player):
		return

	if(!Messages.player_interacted.is_connected(_on_player_interacted)):
		Messages.player_interacted.connect(_on_player_interacted)

	Messages.input_hint_changed.emit("interact")
	pass


func _on_player_exited(node : Node2D) -> void:
	if(node is not Player):
		return

	if(Messages.player_interacted.is_connected(_on_player_interacted)):
		Messages.player_interacted.disconnect(_on_player_interacted)

	Messages.input_hint_changed.emit("")
	pass


func _on_player_interacted(player : Player) -> void:
	# First, because crimson would stop the healing and a fire would undo it
	player.debuffs.remove_all()
	player.burn.stop()
	Messages.player_healed.emit(999)

	if(SaveManager.save_game()):
		save_label.text = SAVED_TEXT
		save_label.self_modulate = Color.WHITE

		save_audio.play(SAVE_SOUND_START)

		# Starting it again resets it, so saving twice never cuts the newer sound short
		save_sound_timer.start(SAVE_SOUND_END - SAVE_SOUND_START)
	else:
		# self_modulate and not modulate, because the animation fades that one
		save_label.text = FAILED_TEXT
		save_label.self_modulate = FAILED_COLOR

		Audio.ui_error()

	animation_player.play("game_saved")
	animation_player.seek(0, true)
