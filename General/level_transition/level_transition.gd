@tool
@icon ("res://General/Icons/level_transition.svg")

class_name LevelTransition extends Node2D

# A special variable that allows for it to be referenced by name, using strings work but this is 
# technically easier
enum SIDE{LEFT, RIGHT, TOP, BOTTOM}

# "or greater variable tells Godot that of user inputs something larger than 16, just accept it
@export_range(2, 16, 1, "or_greater") var size: int = 2
@export var location: SIDE = SIDE.LEFT
@export_file("*.tscn") var target_level: String = ""
@export var target_area: String = "LevelTransition"
