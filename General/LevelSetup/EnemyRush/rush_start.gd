class_name RushStart extends Area2D
# The marker that starts an EnemyRush. The player stands on it and presses interact.
# Its TutorialPrompt child shows the text and the button above the player


signal started


#region / constant variables
const PULSE_TIME : float = 0.8
const PULSE_COLOR : Color = Color(1, 1, 1, 0.45)
#endregion


#region / on-ready variables
@onready var sign_node: Node2D = %Sign
#endregion


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	# Glows until the fight starts
	var tween : Tween = create_tween().set_loops()
	tween.set_trans(Tween.TRANS_SINE)
	tween.tween_property(sign_node, "modulate", PULSE_COLOR, PULSE_TIME)
	tween.tween_property(sign_node, "modulate", Color.WHITE, PULSE_TIME)


func _on_body_entered(body : Node2D) -> void:
	if(body is Player && !Messages.player_interacted.is_connected(_on_player_interacted)):
		Messages.player_interacted.connect(_on_player_interacted)


func _on_body_exited(body : Node2D) -> void:
	if(body is Player):
		stop_listening()


# The player survives scene changes, so don't keep listening after the level is gone
func _exit_tree() -> void:
	stop_listening()


func stop_listening() -> void:
	if(Messages.player_interacted.is_connected(_on_player_interacted)):
		Messages.player_interacted.disconnect(_on_player_interacted)


func _on_player_interacted(_player : Player) -> void:
	stop_listening()
	Audio.ui_success()
	started.emit()

	# Takes the prompt down too
	queue_free()
