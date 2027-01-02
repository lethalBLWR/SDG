class_name PlayerTestTools extends Node
# Everything about the player that is only for testing. The test tools are turned on with a
# button in the pause menu, and never work in an exported game


#region / standard variables
# Abilities that were taken away with the test tools, so they can be given back
var removed_abilities : Array[String] = []
#endregion


#region / on-ready variables
@onready var player: Player = get_parent()

# The state name above the player
@onready var state_label: Label = $"../Label"
#endregion


func _ready() -> void:
	state_label.visible = PlayerHud.has_test_tools()


# - and = change the hp by 3, or by 10 while holding Shift. 0 gives the crimson debuff.
# 9 gives the next rune and the next weapon that the player doesn't have yet
func _unhandled_input(event : InputEvent) -> void:
	if(!PlayerHud.has_test_tools() || event is not InputEventKey || !event.pressed):
		return

	# A level's extra player, or a dead one
	if(player.is_queued_for_deletion() || player.current_state is PlayerStateDeath):
		return

	var amount : float = 3.0
	if(event.shift_pressed):
		amount = 10.0

	if(event.keycode == KEY_MINUS):
		player.hp -= amount
	elif(event.keycode == KEY_EQUAL):
		player.hp += amount
	elif(event.keycode == KEY_0 && !event.is_echo()):
		player.debuffs.add(PlayerDebuffs.Type.CRIMSON)
	elif(event.keycode == KEY_9 && !event.is_echo()):
		give_next_gear()


func give_next_gear() -> void:
	for rune in player.runes.all_runes:
		if(!player.runes.is_owned(rune)):
			player.runes.unlock(rune)
			break

	for weapon in player.weapons.all_weapons:
		if(!player.weapons.is_owned(weapon)):
			player.weapons.unlock(weapon)
			break

	Audio.ui_success()


# Called when the test tools are turned on or off, and after a save is loaded
func update() -> void:
	state_label.visible = PlayerHud.has_test_tools()

	if(!PlayerHud.hide_test_abilities):
		for ability in removed_abilities:
			player.set(ability, true)

		removed_abilities.clear()
		return

	for ability in Player.ABILITIES:
		if(player.get(ability) && !is_kept(ability)):
			player.set(ability, false)
			removed_abilities.append(ability)

	player.equip_usable_weapon()


# True if the player picked it up for real, or turned it on at an AbilityStation
func is_kept(ability : String) -> bool:
	if(SaveManager.persistent_data.get(ability, "") == "acquired"):
		return true

	return SaveManager.persistent_data.get("chosen_" + ability, false)
