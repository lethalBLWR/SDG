@icon("res://Assets/icons/attack_area.svg")
class_name AttackArea extends Area2D

# Only sent when the hit really landed, so not when it was blocked or reflected
signal hit_landed(damage_area : DamageArea)

# Sent right before the damage, so the damage can still be changed for this target
signal about_to_hit(damage_area : DamageArea)


#region / export variables
@export var damage : float = 1

# Sets the player on fire after the hit. 0 hits = doesn't burn
@export_group("Burn")
@export_range(0, 20) var burn_hits : int = 0

# How much hp each burn hit takes
@export var burn_damage : float = 1.0

# Makes enemies take extra damage from the hits after this one (see paralysis.gd)
@export_group("Paralysis")
@export_range(0, 10) var paralysis_stacks : int = 0

# Stops the player from healing for a while (see player_debuffs.gd)
@export_group("Debuffs")
@export var crimson : bool = false

@export_group("Hitbox")
@export var hitbox_size : Vector2 = Vector2(127.75, 42.25) :
	set(value):
		hitbox_size = value
		update_hitbox()

@export var hitbox_offset : Vector2 = Vector2(61.125, -58.125) :
	set(value):
		hitbox_offset = value
		update_hitbox()
#endregion


#region / standard variables
var _attack_id : int = 0

# Lets the player dash through this. The Dashable node sets it. Empty = can't be dashed
var dashable : Dashable

# Lets the player reflect this. The Rewindable node sets it. Empty = can't be reflected
var rewindable : Rewindable
#endregion


#region / on-ready variables
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
#endregion


func _ready() -> void:
	collision_shape.shape = collision_shape.shape.duplicate()
	update_hitbox()
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_body_entered)

	visible = false
	monitorable = false
	monitoring = false
	pass


func _on_body_entered(body : Node2D) -> void:
	if(body is DamageArea):
		hit(body)


func hit(damage_area : DamageArea) -> void:
	about_to_hit.emit(damage_area)

	if(damage_area.take_damage(self)):
		hit_landed.emit(damage_area)


func activate(duration : float = 0.1) -> void:
	_attack_id += 1
	set_active()

	# false = the timer stops while the game is paused
	get_tree().create_timer(duration, false).timeout.connect(_end_attack.bind(_attack_id))


func _end_attack(id : int) -> void:
	if(id == _attack_id):
		set_active(false)


func set_active(value : bool = true) -> void:
	monitoring = value
	visible = value
	pass


func flip(direction_x : float) -> void:
	if(direction_x > 0):
		scale.x = 1
	elif(direction_x < 0):
		scale.x = -1


func update_hitbox() -> void:
	# Inspector values load before the child nodes are ready
	if(!is_node_ready()):
		return

	collision_shape.shape.size = hitbox_size
	collision_shape.position = hitbox_offset
