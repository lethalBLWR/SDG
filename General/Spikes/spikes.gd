class_name Spikes extends TileMapLayer
# Put this on a TileMapLayer that only has spike tiles. Every tile with collision
# hurts the player and sends them back to the last safe ground. TileMapLayers
# that are children of this one count too


#region / export variables
@export_range(0.0, 100.0, 0.5, "or_greater", "suffix:hp") var damage : float = 5.0
#endregion


func _ready() -> void:
	# Run after the player each physics frame, so the player has already moved
	# and its list of collisions is up to date
	process_physics_priority = 1


func _physics_process(_delta: float) -> void:
	var player : Player = get_tree().get_first_node_in_group("Player")
	if(player && is_touching(player)):
		player.respawn_tracker.respawn(damage)


# move_and_slide() remembers everything the player bumped into this frame.
# Check if one of those things is this layer or a layer inside it
func is_touching(player : Player) -> bool:
	for i in player.get_slide_collision_count():
		var hit : Node = player.get_slide_collision(i).get_collider()

		# Empty if it was deleted since then, like when the player dies and stops moving
		if(hit == null):
			continue

		if(hit == self || is_ancestor_of(hit)):
			return true

	return false
