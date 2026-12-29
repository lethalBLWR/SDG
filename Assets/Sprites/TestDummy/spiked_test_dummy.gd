@icon("res://Assets/icons/spiked_test_dummy.svg")
class_name SpikedTestDummy extends Node2D
# A practice target. It never dies, it only reacts to being hit:
# recoil animation + hit spark, then stun stars until the stun ends


#region / export variables
# How long the stun stars stay after the last hit
@export_range(0.1, 5.0, 0.1, "suffix:s") var stun_duration : float = 1.5

# How many times it swings back and forth per second
@export_range(1.0, 20.0, 0.5) var wobble_speed : float = 6.0

# How long the wobble lasts
@export_range(0.1, 3.0, 0.1, "suffix:s") var wobble_duration : float = 0.5

# How far it tilts at the start
@export_range(1.0, 45.0, 1.0, "suffix:°") var wobble_angle : float = 12.0

# How much hp the spikes take from the player per hit
@export_range(0.0, 100.0, 0.5, "or_greater") var hazard_damage : float = 5.0 :
	set(value):
		hazard_damage = value
		update_hazard_damage()
#endregion


#region / standard variables
var wobble_tween : Tween

# 1 = first swing goes right, -1 = first swing goes left
var wobble_direction : float = 1.0
#endregion


#region / on-ready variables
@onready var body_sprite: Sprite2D = %BodySprite
@onready var hit_fx: AnimatedSprite2D = $HitFX
@onready var stun_timer: Timer = $StunTimer
@onready var damage_area: DamageArea = $DamageArea
@onready var hazard_area: HazardArea = %HazardArea
#endregion


func _ready() -> void:
	# The effects only show up after a hit
	hit_fx.visible = false
	update_hazard_damage()

	damage_area.damage_taken.connect(_on_damage_taken)
	hit_fx.animation_finished.connect(_on_hit_fx_animation_finished)


# Passes the Inspector value on to the spikes
func update_hazard_damage() -> void:
	# Inspector values load before the child nodes are ready
	if(!is_node_ready()):
		return
	hazard_area.damage = hazard_damage


# Runs once for every hit
func _on_damage_taken(attack_area : AttackArea) -> void:
	print("Dummy hit for ", damage_area.get_damage(attack_area))

	# Pick one of the two sparks so repeated hits don't look identical
	restart(hit_fx, ["spark", "burst"].pick_random())

	# Starting a running timer resets it, so each hit extends the stun
	stun_timer.start(stun_duration)
	if(attack_area.global_position.x < body_sprite.global_position.x):
		wobble_direction = 1.0
	else:
		wobble_direction = -1.0

	wobble()


# Shows the sprite and plays the animation from its first frame.
# play() alone does nothing if that animation is already playing
func restart(sprite : AnimatedSprite2D, anim_name : String) -> void:
	sprite.visible = true
	sprite.stop()
	sprite.play(anim_name)


func _on_hit_fx_animation_finished() -> void:
	hit_fx.visible = false


# Starts the wobble, or restarts it if it's already running
func wobble() -> void:
	if(wobble_tween):
		wobble_tween.kill()

	wobble_tween = create_tween()

	# Calls _update_wobble every frame, counting from 0 up to wobble_duration
	wobble_tween.tween_method(_update_wobble, 0.0, wobble_duration, wobble_duration)


func _update_wobble(time : float) -> void:
	# Goes from 1 to 0, so the swings shrink until it's upright again
	var fade : float = 1.0 - time / wobble_duration
	body_sprite.rotation_degrees = sin(time * wobble_speed * TAU) * wobble_angle * fade * wobble_direction
