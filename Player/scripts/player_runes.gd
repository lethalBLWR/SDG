class_name PlayerRunes extends Node
# The runes the player has found, and which ones are attached right now.
# To give a rune an effect, check for it where the effect happens:
#	if(player.runes.has_attached("rune_1")):


#region / constant variables
# A found rune is "new" until the player has seen it appear in the menu
const NEW : String = "new"
const SEEN : String = "seen"
#endregion


#region / export variables
# Every rune in the game. A rune's place in this list is also its place in the menu
@export var all_runes : Array[RuneData] = []
#endregion


#region / standard variables
var attached : Array[RuneData] = []
#endregion


# Kept in persistent_data, so a rune that was found but never saved is lost on a reload
func is_owned(rune : RuneData) -> bool:
	return SaveManager.persistent_data.has("owned_" + rune.get_id())


func unlock(rune : RuneData) -> void:
	if(!is_owned(rune)):
		SaveManager.persistent_data["owned_" + rune.get_id()] = NEW


func is_new(rune : RuneData) -> bool:
	return SaveManager.persistent_data.get("owned_" + rune.get_id(), "") == NEW


func mark_seen(rune : RuneData) -> void:
	SaveManager.persistent_data["owned_" + rune.get_id()] = SEEN


func get_new_count() -> int:
	var count : int = 0
	for rune in all_runes:
		if(is_new(rune)):
			count += 1

	return count


# For rune effects. The id is the name of the rune's file, without .tres
func has_attached(id : String) -> bool:
	return get_attached_ids().has(id)


# Any number of runes can be attached at the same time
func set_attached(rune : RuneData, is_attached : bool) -> void:
	attached.erase(rune)

	if(is_attached && is_owned(rune)):
		attached.append(rune)


func get_attached_ids() -> Array[String]:
	var ids : Array[String] = []
	for rune in attached:
		ids.append(rune.get_id())

	return ids


# Called when a save is loaded. Keeps the order they were attached in
func load_attached(ids : Array) -> void:
	attached.clear()

	for id in ids:
		for rune in all_runes:
			if(rune.get_id() == id && is_owned(rune)):
				attached.append(rune)
