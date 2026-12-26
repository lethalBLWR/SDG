class_name PlayerCamera extends Camera2D


#region / export variables
@export var shake_decay_rate : float = 5.0
@export var max_shake_effect : float = 20.0
#endregion


#region / standard variables
var shake_strength : float = 0.0

# Every CameraZone the player is inside of. The last one is the one being used
var zones : Array[CameraZone] = []

# What the camera looks like outside of every zone
var normal_zoom : Vector2
var normal_position : Vector2

var zone_tween : Tween
#endregion


func _ready() -> void:
	normal_zoom = zoom
	normal_position = position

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


func enter_zone(zone : CameraZone) -> void:
	zones.erase(zone)
	zones.append(zone)

	_move_to(zone.get_camera_rect(), normal_zoom * zone.zoom_amount,
		normal_position + zone.camera_shift, zone.move_time)


func exit_zone(zone : CameraZone) -> void:
	var was_used : bool = !zones.is_empty() && zones.back() == zone
	zones.erase(zone)

	if(!was_used):
		return

	# Still inside another zone, so go back to that one
	if(!zones.is_empty()):
		enter_zone(zones.back())
		return

	_move_to(zone.get_normal_rect(), normal_zoom, normal_position, zone.move_time)


# The level is being removed. The camera belongs to the player and stays, so put it
# back right away. The next level's LevelBounds sets the new limits
func forget_zone(zone : CameraZone) -> void:
	if(!zones.has(zone)):
		return

	zones.erase(zone)
	if(zone_tween):
		zone_tween.kill()

	zoom = normal_zoom
	position = normal_position


func _move_to(limits : Rect2i, new_zoom : Vector2, new_position : Vector2, time : float) -> void:
	if(zone_tween):
		zone_tween.kill()

	zone_tween = create_tween().set_parallel()
	zone_tween.tween_property(self, "limit_left", limits.position.x, time)
	zone_tween.tween_property(self, "limit_top", limits.position.y, time)
	zone_tween.tween_property(self, "limit_right", limits.end.x, time)
	zone_tween.tween_property(self, "limit_bottom", limits.end.y, time)

	zone_tween.tween_property(self, "zoom", new_zoom, time)
	zone_tween.tween_property(self, "position", new_position, time)
