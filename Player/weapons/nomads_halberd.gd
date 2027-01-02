class_name NomadsHalberd extends Weapon
# Tap attack to slash, hold it to thrust. The tip of the blade does more damage in both


#region / constant variables
# The hitbox reaches a little past the drawn blade, so the glint is this much closer
const GLINT_INSET : float = 8.0
#endregion


#region / export variables
# 1.5 = the tip does 1.5 times the normal damage
@export_range(1.0, 5.0, 0.05) var tipper_damage_scaler : float = 1.5

# How much of the reach counts as the tip. 0.2 = the last 20%
@export_range(0.05, 1.0, 0.05) var tip_size : float = 0.2

@export var tip_sound : AudioStream

# The flash when the tip hits. Lower the alpha to make it weaker
@export var glint_color : Color = Color(1.0, 0.16, 0.2, 0.85)
@export_range(0.0, 80.0, 1.0, "suffix:px") var glint_size : float = 26.0

@export_group("Thrust")
# How long attack has to be held. Letting go before this is a slash
@export_range(0.05, 1.0, 0.01, "suffix:s") var hold_time : float = 0.2

# Longer than the slash, but only a thin line
@export var thrust_hitbox_size : Vector2 = Vector2(192.75, 36)
@export var thrust_hitbox_offset : Vector2 = Vector2(93.625, -42)

# The step forward. Only on the ground, and it slows down until it stops
@export var lunge_speed : float = 300.0
@export_range(0.0, 1.0, 0.01, "suffix:s") var lunge_time : float = 0.3

# The row of the sprite sheet with the thrust
@export var thrust_row : int = 7
#endregion


#region / standard variables
# Decided right before the hit, so on_hit() knows if it should play the sound and the glint
var is_tip_hit : bool = false

# False while it is a slash
var is_thrusting : bool = false
#endregion


func start_swing(is_held : bool) -> void:
	is_thrusting = is_held


func has_hold_attack() -> bool:
	return true


func get_hold_time() -> float:
	return hold_time


func get_sheet_row() -> int:
	if(is_thrusting):
		return thrust_row

	return data.sheet_row


func get_hitbox_size() -> Vector2:
	if(is_thrusting):
		return thrust_hitbox_size

	return data.hitbox_size


func get_hitbox_offset() -> Vector2:
	if(is_thrusting):
		return thrust_hitbox_offset

	return data.hitbox_offset


func get_lunge_speed() -> float:
	if(is_thrusting):
		return lunge_speed

	return 0.0


func get_lunge_time() -> float:
	if(is_thrusting):
		return lunge_time

	return 0.0


func get_damage_multiplier(damage_area : DamageArea) -> float:
	is_tip_hit = is_at_tip(damage_area)

	if(is_tip_hit):
		return tipper_damage_scaler

	return 1.0


func on_hit(damage_area : DamageArea) -> void:
	if(!is_tip_hit):
		return

	if(tip_sound):
		Audio.play_spatial_sound(tip_sound, damage_area.get_middle())

	VisualEffects.glint(get_tip_position(damage_area), glint_color, glint_size)


# Where the tip of the blade hits the target, in the level
func get_tip_position(damage_area : DamageArea) -> Vector2:
	var player : Player = weapons.player
	var target : Rect2 = damage_area.get_hit_rect()

	# The attack area is flipped when the player looks left
	var side : float = signf(player.attack_area.scale.x)
	var reach : float = get_max_range() - GLINT_INSET
	var tip : Vector2 = player.to_global(Vector2(reach * side, get_hitbox_offset().y))

	# The slash is drawn higher than the middle of its hitbox
	if(!is_thrusting):
		tip.y = player.attack_sprite.global_position.y

	# Low enemies are below the blade, so keep the glint on them
	tip.y = clampf(tip.y, target.position.y, target.end.y)
	return tip


# True if only the tip reaches the target. Uses the side of the target that is closest to
# the player, so it works the same for small and big enemies
func is_at_tip(damage_area : DamageArea) -> bool:
	var player : Player = weapons.player
	var target : Rect2 = damage_area.get_hit_rect()
	var distance : float = 0.0

	# The attack area is flipped when the player looks left, see flip() in attack_area.gd
	if(player.attack_area.scale.x > 0):
		distance = player.to_local(target.position).x
	else:
		distance = -player.to_local(target.end).x

	return distance >= get_max_range() * (1.0 - tip_size)
