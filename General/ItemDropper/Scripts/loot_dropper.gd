@icon("res://Assets/icons/loot_drop.svg")

class_name LootDropper extends Marker2D

@export var items : Array[LootData]

func _ready() -> void:
	if(owner is Enemy):
		owner.was_killed.connect(drop_loot)
		
	elif(owner is Breakable):
		owner.destroyed.connect(drop_loot)
		pass

func drop_loot() -> void:
	for i in items:
		var drop_scene = load(i.item)
		var count : int = randi_range(i.minimum, i.maximum)
	
		for j in count: 
			var drop = drop_scene.instantiate()
			owner.add_sibling.call_deferred(drop)
			drop.global_position = global_position




func _process(delta: float) -> void:
	
	pass
