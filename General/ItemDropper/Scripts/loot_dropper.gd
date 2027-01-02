@icon("res://Assets/icons/loot_drop.svg")
class_name LootDropper extends Marker2D
# Add this to an enemy or a breakable to make it drop items. They appear where this marker is


#region / export variables
@export var items : Array[LootData]
#endregion


func _ready() -> void:
	# Enemy and Slime both have this signal
	if(owner.has_signal("was_killed")):
		owner.was_killed.connect(drop_loot)
	elif(owner is Breakable):
		owner.destroyed.connect(drop_loot)


func drop_loot() -> void:
	for loot in items:
		if(loot == null || loot.item.is_empty()):
			push_warning("%s has a loot slot without an item" % owner.name)
			continue

		if(randf() > loot.drop_chance):
			continue

		var scene : PackedScene = load(loot.item)
		for i in randi_range(loot.minimum, loot.maximum):
			# Deferred, because the physics engine doesn't allow it in the middle of a hit
			spawn.call_deferred(scene, global_position)


# Added next to the enemy and not inside it, so the item stays when the enemy is deleted.
# It is still part of the level, so it is gone once the player leaves
func spawn(scene : PackedScene, pos : Vector2) -> void:
	var drop : Node2D = scene.instantiate()
	owner.add_sibling(drop)
	drop.global_position = pos
	drop.reset_physics_interpolation()

	if(drop is Droppable):
		drop.launch()
