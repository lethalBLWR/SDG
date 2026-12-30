class_name Dashable extends Node
# Lets the player dash through an object without taking damage. The dash protects
# from nothing else.
# Add it as a child of anything that has an AttackArea or HazardArea inside of it


#region / export variables
# Turn off while the object shouldn't let the player through
@export var can_be_dashed : bool = true

# How long the player has to get clear if the dash ends inside of the object
@export_range(0.0, 1.0, 0.01, "suffix:s") var grace_time : float = 0.1
#endregion


#region / standard variables
# The hits that were dodged and could still land. AttackArea -> the player's DamageArea
var dodged : Dictionary[AttackArea, DamageArea] = {}

# How much of the grace is left. Only counts down once the dash is over
var grace_left : float = 0.0
#endregion


func _ready() -> void:
	# Tell every AttackArea in the object about this, so DamageArea can find it.
	# HazardArea extends AttackArea, so those are included
	for area in get_parent().find_children("*", "Area2D", true, false):
		if(area is AttackArea):
			area.dashable = self

	# The object itself can be the AttackArea too
	if(get_parent() is AttackArea):
		get_parent().dashable = self


# Called by the player's DamageArea when this touches them. Returns true if they were
# dashing, so the hit doesn't count
func dodge(attack_area : AttackArea, damage_area : DamageArea) -> bool:
	if(!can_be_dashed || !damage_area.is_dashing):
		return false

	dodged[attack_area] = damage_area
	grace_left = grace_time

	return true


# An AttackArea only hits at the moment it gets touched. That moment was dodged, so
# check here if the player is still inside once the grace is over
func _physics_process(delta : float) -> void:
	if(dodged.is_empty()):
		return

	# keys() is a copy, so erasing in the loop is safe
	for attack_area in dodged.keys():
		if(!attack_area.overlaps_area(dodged[attack_area])):
			dodged.erase(attack_area)

	if(dodged.is_empty()):
		return

	if(dodged.values()[0].is_dashing):
		grace_left = grace_time
		return

	grace_left -= delta
	if(grace_left > 0):
		return

	# Copied and cleared first, because a hit can change the player's state
	var hits : Dictionary[AttackArea, DamageArea] = dodged.duplicate()
	dodged.clear()

	for attack_area in hits:
		attack_area.hit(hits[attack_area])
