class_name NomadsHalberd extends Weapon
# The tip of the blade does more damage


#region / export variables
# 1.5 = the tip does 1.5 times the normal damage
@export_range(1.0, 5.0, 0.05) var tipper_damage_scaler : float = 1.5

# How much of the reach counts as the tip. 0.2 = the last 20%
@export_range(0.05, 1.0, 0.05) var tip_size : float = 0.2

@export var tip_sound : AudioStream
#endregion


#region / standard variables
# Decided right before the hit, so on_hit() knows if it should play the sound
var is_tip_hit : bool = false
#endregion


func get_damage_multiplier(damage_area : DamageArea) -> float:
	is_tip_hit = is_at_tip(damage_area)

	if(is_tip_hit):
		return tipper_damage_scaler

	return 1.0


func on_hit(damage_area : DamageArea) -> void:
	if(is_tip_hit && tip_sound):
		Audio.play_spatial_sound(tip_sound, damage_area.get_middle())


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
