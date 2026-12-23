class_name PlayerCamera extends Camera2D


#region / export variables
@export var shake_decay_rate : float = 5.0
@export var max_shake_effect : float = 20.0
#endregion


#region / standard variables
var shake_strength : float = 0.0
#endregion


func _ready() -> void:
	VisualEffects.camera_shook.connect(_apply_shake)


func _process(delta: float) -> void:
	offset = Vector2(
		randf_range(-shake_strength, shake_strength),
		randf_range(-shake_strength, shake_strength)
	)

	shake_strength = lerp(shake_strength, 0.0, shake_decay_rate * delta)
	pass


func _apply_shake(strength : float) -> void:
	shake_strength = min(strength, max_shake_effect)
	pass

	pass
