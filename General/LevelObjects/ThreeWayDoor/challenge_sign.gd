class_name ChallengeSign extends Sprite2D
# An icon that shows which challenge something belongs to. Turns green once it is finished


#region / constant variables
const UNDONE_COLOR : Color = Color(0.5, 0.52, 0.6)
const DONE_COLOR : Color = Color(0.45, 1.3, 0.45)
const FADE_TIME : float = 0.6
#endregion


#region / export variables
@export_enum("reflect", "dash", "jump") var challenge : String = "reflect"
#endregion


func _ready() -> void:
	if(SaveManager.is_challenge_done(challenge)):
		modulate = DONE_COLOR
	else:
		modulate = UNDONE_COLOR

	Messages.challenge_finished.connect(_on_challenge_finished)


func _on_challenge_finished(finished : String) -> void:
	if(finished != challenge):
		return

	var tween : Tween = create_tween()
	tween.tween_property(self, "modulate", DONE_COLOR, FADE_TIME)
