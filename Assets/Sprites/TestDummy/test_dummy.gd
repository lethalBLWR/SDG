@icon("res://Assets/icons/spiked_test_dummy.svg")
class_name TestDummy extends Node2D
# A practice target. It never dies, it only reacts to being hit:
# recoil animation + hit spark, then stun stars until the stun ends

# How long the stun stars stay after the last hit
@export_range(0.1, 5.0, 0.1, "suffix:s") var stun_duration : float = 1.5

@onready var body_sprite: AnimatedSprite2D = $BodySprite
@onready var hit_fx: AnimatedSprite2D = $HitFX
@onready var stun_fx: AnimatedSprite2D = $StunFX
@onready var stun_timer: Timer = $StunTimer
@onready var damage_area: DamageArea = $DamageArea


func _ready() -> void:
	# The effects only show up after a hit
	hit_fx.visible = false
	stun_fx.visible = false
	
	damage_area.damage_taken.connect(_on_damage_taken)
	stun_timer.timeout.connect(_on_stun_timer_timeout)
	body_sprite.animation_finished.connect(_on_body_animation_finished)
	hit_fx.animation_finished.connect(_on_hit_fx_animation_finished)
	stun_fx.animation_finished.connect(_on_stun_fx_animation_finished)


# Runs once for every hit
func _on_damage_taken(attack_area : AttackArea) -> void:
	print("Dummy hit for ", attack_area.damage)
	restart(body_sprite, "hit")
	# Pick one of the two sparks so repeated hits don't look identical
	restart(hit_fx, ["spark", "burst"].pick_random())
	restart(stun_fx, "stun")
	# Starting a running timer resets it, so each hit extends the stun
	stun_timer.start(stun_duration)


# Shows the sprite and plays the animation from its first frame.
# play() alone does nothing if that animation is already playing
func restart(sprite : AnimatedSprite2D, anim_name : String) -> void:
	sprite.visible = true
	sprite.stop()
	sprite.play(anim_name)


# "break" is the stars shattering when the stun runs out
func _on_stun_timer_timeout() -> void:
	stun_fx.play("break")


# animation_finished only happens for animations with looping OFF
func _on_body_animation_finished() -> void:
	body_sprite.play("idle")


func _on_hit_fx_animation_finished() -> void:
	hit_fx.visible = false


func _on_stun_fx_animation_finished() -> void:
	stun_fx.visible = false
