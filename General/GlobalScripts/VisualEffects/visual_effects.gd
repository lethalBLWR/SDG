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


func land_dust(pos : Vector2) -> void:
	var dust : DustEffect = _create_dust_effect(pos)
	dust.start(DustEffect.TYPE.LAND)


func hit_dust(pos : Vector2) -> void:
	var dust : DustEffect = _create_dust_effect(pos)
	dust.start(DustEffect.TYPE.HIT)


func hit_particles(pos : Vector2, dir : Vector2, settings : HitParticleSettings ) -> void:
	var particles : HitParticles = HIT_PARTICLES.instantiate()
	add_child(particles)
	particles.global_position = pos
	particles.reset_physics_interpolation()
	particles.start(dir, settings)


# A small flash of light. size = how long its points are, in pixels
func glint(pos : Vector2, color : Color, size : float) -> void:
	var new_glint : Glint = Glint.new()
	add_child(new_glint)
	new_glint.global_position = pos
	new_glint.reset_physics_interpolation()

	# In front of the player, which has a z_index of 1
	new_glint.z_index = 2
	new_glint.start(color, size)


func camera_shake(strength : float = 1.0) -> void:
	camera_shook.emit(strength)
