extends Node

@onready var ability_dash: TextureRect = %Dash
@onready var ability_rewind: TextureRect = %Rewind
@onready var ability_wall_jump: TextureRect = %WallJump
@onready var ability_double_jump: TextureRect = %DoubleJump





func _ready() -> void:
	var player : Player = get_tree().get_first_node_in_group("Player")
	ability_dash.visible = player.dash
	ability_rewind.visible = player.rewind
	ability_wall_jump.visible = player.wall_jump
	ability_double_jump.visible = player.double_jump
	pass

	
	
	pass
