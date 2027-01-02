class_name Projectile extends CharacterBody2D


@export var horizontal_only : bool = false
@export var move_speed : float = 150.0
@export var lifetime : float = 5.0
@export_range(0.0, 2.0, 0.05) var gravity_strength : float = 0.0

@export_category("Audio")
@export var spawn_audio : AudioStream
@export var destroy_audio : AudioStream

# The shortest a flight can take. Without this, a target right above would divide by 0
const MIN_FLIGHT_TIME : float = 0.3

var gravity : float = 980
var target_position : Vector2
var animation_player : AnimationPlayer
var attack_area : AttackArea
var sprite : Sprite2D

# Stops it from being destroyed twice, like when it hits the player and a wall together
var is_destroyed : bool = false


func _ready() -> void:
	for c in get_children():
		if c is AttackArea:
			attack_area = c
			attack_area.set_active()
			attack_area.hit_landed.connect( _on_hit_landed )
		elif c is AnimationPlayer:
			animation_player = c
		elif c is Sprite2D:
			sprite = c
			if velocity.x < 0:
				sprite.flip_h = true
	_lifetime_timer()
	pass
	

func _physics_process(delta: float) -> void:
	if(is_destroyed):
		return

	velocity.y += gravity * gravity_strength * delta
	update_tilt()

	var col : KinematicCollision2D = move_and_collide(velocity * delta)
	if(col):
		destroy()
	pass



# Call this after add_child() and after setting the position, because it aims from there
func start(_target_position : Vector2) -> void:
	target_position = _target_position
	
	var distance_x : float = target_position.x - global_position.x
	velocity.x = sign(distance_x) * move_speed	
	
	if(horizontal_only):
		gravity_strength = 0.0
	else: 
		var fall_speed : float = gravity * gravity_strength
		var distance_y : float = target_position.y - global_position.y
		var time : float = maxf(abs(distance_x) / move_speed, MIN_FLIGHT_TIME)
		velocity.x = distance_x / time
		
		# rearrage the suvat equation for velocity 
		velocity.y = (distance_y - (0.5 * fall_speed * time * time)) / time
		pass
	
	if(sprite && velocity.x < 0):
		sprite.flip_h = true

	update_tilt()
	
	if(spawn_audio):
		Audio.play_spatial_sound(spawn_audio, global_position)
	
	
	
	
	pass


# Points the picture where it is flying
func update_tilt() -> void:
	if(!sprite):
		return

	sprite.rotation = velocity.angle()

	# A flipped picture already points left, so turn it half way around
	if(sprite.flip_h):
		sprite.rotation += PI


func _lifetime_timer() -> void:
	# false = the timer stops while the game is paused
	await get_tree().create_timer(lifetime, false).timeout
	destroy()
	
	
func _on_hit_landed(_damage_area : DamageArea) -> void: 
	destroy.call_deferred()
	pass
	
func destroy() -> void: 
	if(is_destroyed):
		return

	is_destroyed = true
	velocity = Vector2.ZERO
	gravity_strength = 0.0

	if(destroy_audio):
		Audio.play_spatial_sound(destroy_audio, global_position)
	
	if(attack_area):
		attack_area.set_active(false)
		
	if(animation_player):
		if(animation_player.has_animation("destroy")):
			animation_player.play("destroy")
			await animation_player.animation_finished
			
			
			
	queue_free()
	pass
	
