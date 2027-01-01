@icon("res://Assets/icons/enemy.svg")

class_name Slime extends CharacterBody2D

# LootDropper listens for this, same as on Enemy
signal was_killed()

#region // Variables 
@export var health : float = 20.0
@export var move_speed : float = 30.0
@export var damage : float = 5.0
@export var face_left_on_start : bool = false 
@export var death_sound : AudioStream 

@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var hazard_area: HazardArea = $HazardArea
@onready var damage_area: DamageArea = $DamageArea
@onready var edge_detector: EdgeDetector = $EdgeDetector



var dir : float = 1.0
var move_tween : Tween 
#endregion





# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	animation_player.play("walk")
	animation_player.animation_finished.connect(_on_animation_finished)
	change_direction(-1.0 
	if(face_left_on_start) 
	else(1.0))
	damage_area.damage_taken.connect(_on_damage_taken)

	# Pass the Inspector value on to the area that hurts the player
	hazard_area.damage = damage
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
func _physics_process(delta: float) -> void:
	if(should_turn_around()):
		change_direction(-dir)
	velocity += get_gravity() * delta
	velocity.x = dir * move_speed
	move_and_slide()
	pass


func change_direction(new_dir : float) -> void: 
	dir = new_dir 
	edge_detector.direction_changed(dir)
	if(dir < 0): 
		sprite_2d.flip_h = true
	elif(dir > 0): 
		sprite_2d.flip_h = false
	
	pass
	

# True if the slime is walking into a wall, or there is no ground in front of it
func should_turn_around() -> bool:
	# Dead, or still being knocked back
	if(health <= 0 || (move_tween && move_tween.is_running())):
		return false

	# The normal points away from the wall. Opposite signs = walking towards it
	if(is_on_wall() && get_wall_normal().x * dir < 0):
		return true

	return is_on_floor() && edge_detector.is_at_edge()


func _on_damage_taken(attack_area : AttackArea) -> void: 
	# Already dead, so a second hit in the same frame can't kill it twice
	if(health <= 0):
		return

	# get_damage() adds the extra damage from paralysis
	health -= damage_area.get_damage(attack_area)
	knockback(attack_area.global_position)

	if(health > 0):
		# play() alone does nothing if the slime is already stunned
		animation_player.stop()
		animation_player.play("stun")
	
	
	else: 
		animation_player.play("death")
		if(death_sound):
			Audio.play_spatial_sound(death_sound, global_position)
		damage_area.queue_free()
		hazard_area.queue_free()
		was_killed.emit()
	
	
	pass
func _on_animation_finished(anim_name : String) -> void: 
	if(anim_name == "stun"):
		animation_player.play("walk")
	elif(anim_name == "death"):
		queue_free()
	pass
	
	
func knockback(attack_area_pos : Vector2) -> void: 
	# The way it is facing, and not dir, because dir is still changing if it gets hit
	# again during a knockback
	var to : float = -1.0 if sprite_2d.flip_h else 1.0
	var from : float = to
	
	# Pushed away from whoever is attacking
	if(attack_area_pos.x < global_position.x):
		from += 2
	else: 
		from -= 2
	
	if(move_tween): 
		move_tween.kill()
	
	dir = from
	
	
	if(health <= 0):
		to = 0
	
	
	move_tween = create_tween()
	
	move_tween.tween_property(self, "dir", to, 0.3)
	
	pass
