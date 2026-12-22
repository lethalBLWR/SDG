class_name HitParticles extends GPUParticles2D


func start(dir : Vector2, settings : HitParticleSettings) -> void:
	if(settings):
		amount = settings.count 
		modulate = settings.color 
		texture = settings.texture 
	# Every burst shares one material, so copy it before changing the direction
	process_material = process_material.duplicate()
	process_material.direction = Vector3(dir.x, dir.y, 0)
	emitting = true
	await finished 
	queue_free()
	
	pass
