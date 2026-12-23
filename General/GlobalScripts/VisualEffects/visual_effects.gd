extends Node

signal camera_shook(strength : float)


#region / constant variables
const DUST_EFFECT = preload("uid://c0585spiwlp3l")
const HIT_PARTICLES = preload("uid://bxm5ry00bihb")
#endregion


func _create_dust_effect(pos : Vector2) -> DustEffect:
	var dust : DustEffect = DUST_EFFECT.instantiate()
	add_child(dust)
	dust.global_position = pos
	return dust


func jump_dust(pos : Vector2) -> void:
	var dust : DustEffect = _create_dust_effect(pos)
	dust.start(DustEffect.TYPE.JUMP)
	pass


func land_dust(pos : Vector2) -> void:
	var dust : DustEffect = _create_dust_effect(pos)
	dust.start(DustEffect.TYPE.LAND)


func hit_dust(pos : Vector2) -> void:
	var dust : DustEffect = _create_dust_effect(pos)
	dust.start(DustEffect.TYPE.HIT)
	pass


func hit_particles(pos : Vector2, dir : Vector2, settings : HitParticleSettings ) -> void:
	var particles : HitParticles = HIT_PARTICLES.instantiate()
	add_child(particles)
	particles.global_position = pos
	particles.start(dir, settings)
	pass


func camera_shake(strength : float = 1.0) -> void:
	camera_shook.emit(strength)
