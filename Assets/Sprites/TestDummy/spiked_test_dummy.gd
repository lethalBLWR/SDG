@icon("res://Assets/icons/spiked_test_dummy.svg")
class_name SpikeDummy extends Node2D
# A practice target with a still sprite. It never dies, it only shows a
# hit spark. The hit sound comes from the DamageArea's Audio

@onready var hit_fx: AnimatedSprite2D = $HitFX
@onready var damage_area: DamageArea = $DamageArea


func _ready() -> void:
	# The spark only shows up after a hit
	hit_fx.visible = false
	damage_area.damage_taken.connect(_on_damage_taken)
	hit_fx.animation_finished.connect(_on_hit_fx_animation_finished)


# Runs once for every hit
func _on_damage_taken(attack_area : AttackArea) -> void:
	print("Spike dummy hit for ", attack_area.damage)
	hit_fx.visible = true
	# stop() first, so a quick second hit restarts the spark
	hit_fx.stop()
	hit_fx.play(["spark", "burst"].pick_random())


func _on_hit_fx_animation_finished() -> void:
	hit_fx.visible = false
