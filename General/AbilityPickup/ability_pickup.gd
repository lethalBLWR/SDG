@tool
@icon("res://Assets/icons/ability_pickup.svg")

class_name AbilityPickup extends Node2D

enum Type{
	DOUBLE_JUMP, DASH, WALL_JUMP, REWIND, WEAPON_SWAP
}

@export var type : Type = Type.DOUBLE_JUMP :
	set(value):
		type = value
		_set_animation()
		
@onready var abilty_sprite: Sprite2D = %AbiltySprite
@onready var orb_sprite: Sprite2D = %OrbSprite
@onready var ability_anim: AnimationPlayer = %AbilityAnim
@onready var orb_anim: AnimationPlayer = %OrbAnim
@onready var breakable: Breakable = %Breakable

	
		
		
		
func _ready() -> void:
	_set_animation()
	
	if(Engine.is_editor_hint()):
		
		return
	if(SaveManager.persistent_data.get_or_add
	(get_ability_name(),"") == "acquired"):
		queue_free()
		return
		
	
	breakable.destroyed.connect(_on_destroyed)
	breakable.damage_taken.connect(_on_damage_taken)
	pass

func _on_destroyed() -> void:
	SaveManager.persistent_data[get_ability_name()] = "acquired"
	_reward_ability()
	orb_anim.play("destroy")
	await orb_anim.animation_finished
	queue_free()


func _reward_ability() -> void: 
	var player : Player = get_tree().get_first_node_in_group("Player")
	match type: 
		Type.DASH:
			player.dash = true
		Type.DOUBLE_JUMP:
			player.double_jump = true
		Type.WALL_JUMP:
			player.wall_jump = true
		Type.REWIND:
			player.rewind = true
		Type.WEAPON_SWAP:
			player.weapon_swap = true
	
	
	
func _on_damage_taken() -> void:
	orb_sprite.frame += 1
	
	
	
	
func _set_animation() -> void: 
	if(!ability_anim): 
		ability_anim = %AbilityAnim
	ability_anim.play(get_ability_name())
	pass
	
	
func get_ability_name() -> String:
	match type: 
		Type.DOUBLE_JUMP:
			return "double_jump"
		Type.DASH:
			return "dash"
		Type.WALL_JUMP:
			return "wall_jump"
		Type.REWIND:
			return "rewind"
		Type.WEAPON_SWAP:
			return "weapon_swap"
	
	return ""
