class_name RushVisit extends Node
# The player can turn abilities on and off before the rush. This gives back the ones they
# had once they leave it. Put one in the first room of the rush, and one in the level that
# the player came from


enum Place {
	RUSH,     # the first room of the rush: remembers the abilities
	OUTSIDE,  # the level before it: gives them back
}


#region / export variables
@export var place : Place = Place.RUSH
#endregion


func _ready() -> void:
	# A loaded save sets up the player after _ready(), so wait until that is done
	SceneManager.load_scene_finished.connect(_on_load_scene_finished)


func _on_load_scene_finished() -> void:
	var player : Player = get_tree().get_first_node_in_group("Player")
	if(player == null):
		return

	if(place == Place.RUSH):
		remember_abilities(player)
	else:
		give_back_abilities(player)


func remember_abilities(player : Player) -> void:
	# Coming back from the last room, where the abilities are already the chosen ones
	if(RushRun.is_visiting()):
		return

	# In persistent_data, so it is still right after saving inside the rush
	var abilities : Dictionary = {}
	for ability in Player.ABILITIES:
		abilities[ability] = player.get(ability)

	SaveManager.persistent_data[RushRun.VISIT_KEY] = abilities


func give_back_abilities(player : Player) -> void:
	if(!RushRun.is_visiting()):
		return

	var abilities : Dictionary = SaveManager.persistent_data[RushRun.VISIT_KEY]
	for ability in abilities:
		player.choose_ability(ability, abilities[ability])

	SaveManager.persistent_data.erase(RushRun.VISIT_KEY)
