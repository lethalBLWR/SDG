class_name LootData extends Resource
# One kind of item that can drop, and how much of it


@export_file("*.tscn") var item : String
@export var minimum : int = 1
@export var maximum : int = 1

# 0 = never, 1 = always. Rolled once for the whole amount, not for every single item
@export_range(0.0, 1.0, 0.05) var drop_chance : float = 0.5
