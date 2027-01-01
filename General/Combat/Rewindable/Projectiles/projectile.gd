class_name Projectile extends CharacterBody2D


@export var horizontal_only : bool = false
@export var move_speed : float = 150.0
@export var lifetime : float = 5.0
@export_range(0.0, 2.0, 0.05) var gravity_strength : float = 0.0

@export_category("Audio")
@export var spawn_audio : AudioStream
@export var destroy_audio : AudioStream

var gravity : float = 980
var target_position : Vector2
var animation_player : AnimationPlayer
var attack_area : AttackArea
var sprite : Sprite2D


func _ready() -> void:
	for c in get_children():
		if c is AttackArea:
			attack_area = c
			attack_area.set_active()
			attack_area.damage_dealt.connect( _on_damage_dealt )
		elif c is AnimationPlayer:
			animation_player = c
		elif c is Sprite2D:
			sprite = c
			if velocity.x < 0:
				sprite.flip_h = true
	pass
	
func _lifetime_timer() -> void:
	await get_tree().create_timer(lifetime).timeout
	destroy()
	
	
func _on_damage_dealt() -> void: 
	destroy.call_deferred()
	pass
	
func destroy() -> void: 
	pass
	
