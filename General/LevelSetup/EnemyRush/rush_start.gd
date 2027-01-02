class_name RushStart extends Area2D
# The marker that starts an EnemyRush. The player stands on it and presses interact.
# Its TutorialPrompt child shows the text and the button above the player


signal started


#region / constant variables
const PULSE_TIME : float = 0.8
const PULSE_COLOR : Color = Color(1, 1, 1, 0.45)
#endregion


#region / standard variables
var listener : InteractListener
#endregion


#region / on-ready variables
@onready var sign_node: Node2D = %Sign
#endregion


func _ready() -> void:
	listener = InteractListener.new()
	listener.hint = ""   # the TutorialPrompt already shows the button
	listener.interacted.connect(_on_player_interacted)
	add_child(listener)
	listener.watch(self)

	# Glows until the fight starts
	var tween : Tween = create_tween().set_loops()
	tween.set_trans(Tween.TRANS_SINE)
	tween.tween_property(sign_node, "modulate", PULSE_COLOR, PULSE_TIME)
	tween.tween_property(sign_node, "modulate", Color.WHITE, PULSE_TIME)


func _on_player_interacted(_player : Player) -> void:
	listener.stop()
	Audio.ui_success()
	started.emit()

	# Takes the prompt down too
	queue_free()
