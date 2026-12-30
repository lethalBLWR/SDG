class_name PlayerDebuffs extends Node
# Bad effects that last a few seconds on the player. Attacks start them, see "Debuffs"
# in attack_area.gd.
# To add a new one: add it to Type, give it a duration, and check has() where it matters


enum Type { CRIMSON }


#region / export variables
# Crimson: red thorns grow over Bask, and the player can't heal
@export_range(0.5, 30.0, 0.5, "suffix:s") var crimson_duration : float = 7.0
#endregion


#region / standard variables
# Every debuff the player has, and how many seconds each one has left
var active : Dictionary[Type, float] = {}
#endregion


func _ready() -> void:
	# A level's extra player gets deleted (see player.gd), so it can't change the HUD
	if(get_tree().get_first_node_in_group("Player") != get_parent()):
		return

	# The last player could have been removed in the middle of one
	for type in Type.values():
		Messages.player_debuff_changed.emit(type, false)


func _physics_process(delta : float) -> void:
	# keys() is a copy, so debuffs can be removed during the loop
	for type in active.keys():
		active[type] -= delta
		if(active[type] <= 0):
			remove(type)


# Getting the same one again starts its time over instead of adding up
func add(type : Type) -> void:
	active[type] = get_duration(type)
	Messages.player_debuff_changed.emit(type, true)


func remove(type : Type) -> void:
	if(active.erase(type)):
		Messages.player_debuff_changed.emit(type, false)


func remove_all() -> void:
	for type in active.keys():
		remove(type)


func has(type : Type) -> bool:
	return active.has(type)


func can_heal() -> bool:
	return !has(Type.CRIMSON)


func get_duration(type : Type) -> float:
	match type:
		Type.CRIMSON:
			return crimson_duration

	return 0.0
