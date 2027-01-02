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

# How far the view still has to slide after a zone changed it
var slide_offset : Vector2 = Vector2.ZERO
#endregion


func _ready() -> void:
	normal_zoom = zoom
	normal_position = position

	VisualEffects.camera_shook.connect(_apply_shake)


# In the physics step, because that is when the player moves
func _physics_process(delta: float) -> void:
	# LevelBounds sets its limits just after the level starts, so make sure the zone wins
	if(!zones.is_empty()):
		_set_limits(zones.back().get_camera_rect())

	offset = slide_offset + Vector2(
		randf_range(-shake_strength, shake_strength),
		randf_range(-shake_strength, shake_strength)
	)

	shake_strength = lerp(shake_strength, 0.0, shake_decay_rate * delta)


func _apply_shake(strength : float) -> void:
	shake_strength = min(strength, max_shake_effect)


func enter_zone(zone : CameraZone) -> void:
	zones.erase(zone)
	zones.append(zone)

	_move_to(zone.get_camera_rect(), normal_zoom * zone.zoom_amount,
		normal_position + zone.camera_shift, zone.get_move_time())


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

	slide_offset = Vector2.ZERO
	zoom = normal_zoom
	position = normal_position
	reset_physics_interpolation()


# The new limits are used right away. The jump that would cause is saved in slide_offset,
# which then shrinks to zero, so the view starts and stops gently
func _move_to(limits : Rect2i, new_zoom : Vector2, new_position : Vector2, time : float) -> void:
	var old_view : Vector2 = _get_view_center() + slide_offset
	_set_limits(limits)
	slide_offset = old_view - _get_view_center()

	# Now and not in the next _physics_process(), so there is no flicker
	offset = slide_offset

	if(zone_tween):
		zone_tween.kill()

	# No time = no movement, used when the level starts
	if(time <= 0):
		slide_offset = Vector2.ZERO
		zoom = new_zoom
		position = new_position
		return

	zone_tween = create_tween().set_parallel()
	zone_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	zone_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	zone_tween.tween_property(self, "slide_offset", Vector2.ZERO, time)
	zone_tween.tween_property(self, "zoom", new_zoom, time)
	zone_tween.tween_property(self, "position", new_position, time)


func _set_limits(limits : Rect2i) -> void:
	limit_left = limits.position.x
	limit_top = limits.position.y
	limit_right = limits.end.x
	limit_bottom = limits.end.y


# Where the middle of the screen is once the limits have stopped the camera
func _get_view_center() -> Vector2:
	var half : Vector2 = get_viewport_rect().size / zoom / 2.0
	var center : Vector2 = global_position

	center.x = minf(maxf(center.x, limit_left + half.x), limit_right - half.x)
	center.y = maxf(minf(center.y, limit_bottom - half.y), limit_top + half.y)
	return center
