class_name PlayerSprite extends Sprite2D


#region / constant variables
# Dash trail colors, from newest to oldest
const GOLD := Color("#D6B872")
const BRONZE := Color("#855938")
const MAROON_FADED := Color("#59292B00") # The last 00 makes it invisible
#endregion


#region / standard variables
var tween : Tween
var grab_tween : Tween
#endregion


#region / on-ready variables
# Where the sprite normally sits, so wall_grab() always ends in the right place
@onready var rest_position : Vector2 = position
@onready var rest_scale : Vector2 = scale
#endregion


# Flashes the player gold, then fades back to normal
func tween_color(duration : float = 0.25, color : Color = GOLD) -> void:
	if(tween):
		tween.kill()

	self_modulate = color

	tween = create_tween()
	tween.tween_property(self, "self_modulate", Color.WHITE, duration)


# Eases the sprite into a wall grab. Only the picture moves, never the player's body.
# slide = where the sprite starts, so it doesn't jump sideways with the body
# dip = how far it sinks before the hands catch it
# squash = the scale at the strongest point of the grab (1, 1 = no squash)
func wall_grab(slide : Vector2, dip : float, squash : Vector2, duration : float) -> void:
	if(grab_tween):
		grab_tween.kill()

	position = rest_position
	scale = rest_scale
	if(duration <= 0):
		return

	# The tween only starts next frame, so set the starting pose now to avoid a flicker
	_pose_wall_grab(0.0, slide, dip, squash)

	# Calls the function below every frame, with a number going from 0 to 1
	grab_tween = create_tween()
	grab_tween.tween_method(_pose_wall_grab.bind(slide, dip, squash), 0.0, 1.0, duration)


func _pose_wall_grab(t : float, slide : Vector2, dip : float, squash : Vector2) -> void:
	# 1 -> 0, quick at first and slow at the end
	var slide_left : float = (1.0 - t) * (1.0 - t)

	# 0 -> 1 -> 0, strongest in the middle
	var strength : float = sin(t * PI)

	position = rest_position + slide * slide_left + Vector2(0, dip * strength)
	scale = rest_scale * Vector2.ONE.lerp(squash, strength)


# Leaves a copy of the sprite behind that ages from gold to bronze to maroon.
# The oldest copies are the furthest back, so together they form the trail
func ghost() -> void:
	var p : Node2D = get_parent()
	var effect : Node2D = Node2D.new()

	p.add_sibling(effect)

	# Placed before the player in the tree, so it draws behind them
	effect.get_parent().move_child(effect, p.get_index())
	effect.z_index = p.z_index
	effect.global_position = p.global_position
	effect.reset_physics_interpolation()
	effect.modulate = GOLD

	var sprite_copy : Sprite2D = duplicate()

	# Don't copy the flash from tween_color()
	sprite_copy.self_modulate = Color.WHITE
	effect.add_child(sprite_copy)

	# modulate also colors the children (self_modulate wouldn't).
	# The steps run one after another
	var t : Tween = effect.create_tween()

	t.tween_property(effect, "modulate", BRONZE, 0.15)
	t.tween_property(effect, "modulate", MAROON_FADED, 0.25)
	t.tween_callback(effect.queue_free)
