extends Node

const DUST_EFFECT = preload("uid://c38d7o37lih5e")

signal camera_shook(strength : float)

func _create_dust_effect(pos : Vector2) -> DustEffect:
	var dust : DustEffect = DUST_EFFECT.insantiate()
	add_child(dust)
	dust.global_position = pos
	return dust


func jump_dust(pos : Vector2) -> void:
	var dust : DustEffect = _create_dust_effect(pos)
	dust.start(DustEffect.TYPE.LAND)
	pass
	

func land_dust(pos : Vector2) -> void:
	_create_dust_effect(pos)


func hit_dust(pos : Vector2) -> void:
	var dust : DustEffect = _create_dust_effect(pos)
	dust.start(DustEffect.TYPE.HIT)
	pass
	
	
	
func hit_particles() -> void: 
	pass
	

func _camera_shake(strength : float = 1.0) -> void: 
	camera_shook.emit(strength)
