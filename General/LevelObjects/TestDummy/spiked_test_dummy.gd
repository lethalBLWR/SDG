@icon("res://Assets/icons/spiked_test_dummy.svg")
class_name SpikedTestDummy extends BaseTestDummy
# The practice target with spikes that hurt the player. It swings away from whoever hits it.
# The wobble and the hit spark are in base_test_dummy.gd


#region / export variables
# How much hp the spikes take from the player per hit
@export_range(0.0, 100.0, 0.5, "or_greater") var hazard_damage : float = 5.0 :
	set(value):
		hazard_damage = value
		update_hazard_damage()
#endregion


#region / on-ready variables
@onready var body_sprite: Sprite2D = %BodySprite
@onready var hazard_area: HazardArea = %HazardArea
#endregion


func _ready() -> void:
	super()
	body = body_sprite
	update_hazard_damage()


# Passes the Inspector value on to the spikes
func update_hazard_damage() -> void:
	# Inspector values load before the child nodes are ready
	if(!is_node_ready()):
		return

	hazard_area.damage = hazard_damage


func _on_damage_taken(attack_area : AttackArea) -> void:
	# Before the wobble starts, because it uses this
	if(attack_area.global_position.x < body_sprite.global_position.x):
		wobble_direction = 1.0
	else:
		wobble_direction = -1.0

	super(attack_area)
