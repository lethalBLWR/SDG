@icon("res://Assets/icons/test_dummy.svg")
class_name TestDummy extends BaseTestDummy
# The practice target that also recoils and shows stun stars until the stun ends.
# The wobble and the hit spark are in base_test_dummy.gd


#region / on-ready variables
@onready var body_sprite: AnimatedSprite2D = $BodySprite
@onready var stun_fx: AnimatedSprite2D = $StunFX
#endregion


func _ready() -> void:
	super()
	body = body_sprite
	stun_fx.visible = false

	stun_timer.timeout.connect(_on_stun_timer_timeout)
	body_sprite.animation_finished.connect(_on_body_animation_finished)
	stun_fx.animation_finished.connect(_on_stun_fx_animation_finished)


func _on_damage_taken(attack_area : AttackArea) -> void:
	super(attack_area)
	restart(body_sprite, "hit")
	restart(stun_fx, "stun")


# "break" is the stars shattering when the stun runs out
func _on_stun_timer_timeout() -> void:
	stun_fx.play("break")


# animation_finished only happens for animations with looping OFF
func _on_body_animation_finished() -> void:
	body_sprite.play("idle")


func _on_stun_fx_animation_finished() -> void:
	stun_fx.visible = false
