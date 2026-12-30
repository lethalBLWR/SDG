extends Node

@onready var ability_dash: TextureRect = %Dash
@onready var ability_rewind: TextureRect = %Rewind
@onready var ability_wall_jump: TextureRect = %WallJump
@onready var ability_double_jump: TextureRect = %DoubleJump
@onready var ability_weapon_swap: TextureRect = %WeaponSwap

# These need ephemera, which only the second weapon gives, so they show up with Weapon Swap
@onready var spell_radiate: TextureRect = %Radiate
@onready var spell_attuned: TextureRect = %Attuned





func _ready() -> void:
	update_list()


# Also called by the pause menu when the test tools are turned on or off
func update_list() -> void:
	var player : Player = get_tree().get_first_node_in_group("Player")

	# No player when this scene is run on its own (F6), so there is nothing to check
	if(player == null):
		return

	ability_dash.visible = player.dash
	ability_rewind.visible = player.rewind
	ability_wall_jump.visible = player.wall_jump
	ability_double_jump.visible = player.double_jump
	ability_weapon_swap.visible = player.weapon_swap
	spell_radiate.visible = player.weapon_swap
	spell_attuned.visible = player.weapon_swap
	pass

	
	
	pass
