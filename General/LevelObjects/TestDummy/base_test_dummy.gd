class_name BaseTestDummy extends Node2D
# What both practice targets have in common. They never die, they only react to being hit:
# a wobble and a hit spark, then a stun that ends by itself.
# The scripts that extend this set "body" to the sprite that should wobble


#region / export variables
# How long the stun stars stay after the last hit
@export_range(0.1, 5.0, 0.1, "suffix:s") var stun_duration : float = 1.5

# How many times it swings back and forth per second
@export_range(1.0, 20.0, 0.5) var wobble_speed : float = 6.0

# How long the wobble lasts
@export_range(0.1, 3.0, 0.1, "suffix:s") var wobble_duration : float = 0.5

# How far it tilts at the start
@export_range(1.0, 45.0, 1.0, "suffix:°") var wobble_angle : float = 12.0
#endregion


#region / standard variables
var body : Node2D
var wobble_tween : Tween

# 1 = first swing goes right, -1 = first swing goes left
var wobble_direction : float = 1.0
#endregion


#region / on-ready variables
@onready var hit_fx: AnimatedSprite2D = $HitFX
@onready var stun_timer: Timer = $StunTimer
@onready var damage_area: DamageArea = $DamageArea
#endregion


func _ready() -> void:
	# The effects only show up after a hit
	hit_fx.visible = false

	damage_area.damage_taken.connect(_on_damage_taken)
	hit_fx.animation_finished.connect(_on_hit_fx_animation_finished)


# Runs once for every hit
func _on_damage_taken(attack_area : AttackArea) -> void:
	print("Dummy hit for ", damage_area.get_damage(attack_area))

	# Pick one of the two sparks so repeated hits don't look identical
	restart(hit_fx, ["spark", "burst"].pick_random())

	# Starting a running timer resets it, so each hit extends the stun
	stun_timer.start(stun_duration)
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
	body.rotation_degrees = sin(time * wobble_speed * TAU) * wobble_angle * fade * wobble_direction
