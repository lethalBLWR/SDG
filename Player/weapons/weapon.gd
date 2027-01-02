class_name Weapon extends Node
# The general weapon, like PlayerState is for the states. These are nodes under PlayerWeapons
# in player.tscn.
#
# The numbers and the look (name, speed, range, sand per hit...) are in its WeaponData.
# A weapon that does something special gets its own script that extends this one, and
# overrides the functions below. The others use this script, and don't need their own node


#region / export variables
@export var data : WeaponData
#endregion


#region / on-ready variables
@onready var weapons: PlayerWeapons = get_parent()
#endregion


# Runs at the start of every swing. is_held = the attack button was held long enough for
# the hold attack
func start_swing(_is_held : bool) -> void:
	pass


#region // The hold attack. Only for weapons that do something else when attack is held
func has_hold_attack() -> bool:
	return false


# How long attack has to be held
func get_hold_time() -> float:
	return 0.0
#endregion


#region // What this swing looks like, and where it hits
func get_sheet_row() -> int:
	return data.sheet_row


func get_hitbox_size() -> Vector2:
	return data.hitbox_size


func get_hitbox_offset() -> Vector2:
	return data.hitbox_offset


# How far this swing reaches in front of the player
func get_max_range() -> float:
	return get_hitbox_offset().x + get_hitbox_size().x / 2.0
#endregion


# The step forward at the start of this swing. 0 = no step
func get_lunge_speed() -> float:
	return 0.0


func get_lunge_time() -> float:
	return 0.0


# Runs right before a hit, once for every target. 1 = normal damage
func get_damage_multiplier(_damage_area : DamageArea) -> float:
	return 1.0


# Runs right after a hit landed, once for every target
func on_hit(_damage_area : DamageArea) -> void:
	pass
