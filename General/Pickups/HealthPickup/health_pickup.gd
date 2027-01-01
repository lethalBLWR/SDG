class_name HealthPickup extends CharacterBody2D

const HEALTH_UP_AUDIO = preload("res://Assets/audio/player/health_up.wav")

@export var heal_amount : float = 10
@export var heart_bounce_amount : float = 0.45
@export var heart_bounce_amount_x : float = 0.75
var bouce_count : int = 8
 
@onready var area_2d : Area2D = %Area2D

func _ready() -> void:
	area_2d.body_entered.connect(_on_player_entered)


func _on_player_entered(n : Node2D) -> void:
	if(n is Player):
		n.hp += heal_amount
		area_2d.body_entered.disconnect(_on_player_entered)
		Audio.play_spatial_sound(HEALTH_UP_AUDIO, global_position)
		queue_free()
	pass


func _physics_process(delta: float) -> void:
	if(bouce_count > 0):
		velocity += get_gravity() * delta
		var collision : KinematicCollision2D = move_and_collide(velocity * delta)
		if(collision):
			bouce_count -= 1
			velocity = velocity.bounce(collision.get_normal()) * heart_bounce_amount
			velocity.x *= heart_bounce_amount_x
	pass
