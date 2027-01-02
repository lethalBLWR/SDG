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


# How far this weapon reaches in front of the player
func get_max_range() -> float:
	return data.hitbox_offset.x + data.hitbox_size.x / 2.0


# Runs right before a hit, once for every target. 1 = normal damage
func get_damage_multiplier(_damage_area : DamageArea) -> float:
	return 1.0


# Runs right after a hit landed, once for every target
func on_hit(_damage_area : DamageArea) -> void:
	pass
