class_name ESStun extends EnemyState

# EnemyState class will inherit the following variables:
# @export var animation_name : String = "idle"
# var state_machine : EnemyStateMachine
# var enemy : Enemy
# var blackboard : Blackboard

@export var knockback_strength : float = 100.0
var vel_x : float = 0.0
var duration : float = 0.0 
var timer : float = 0.0

func enter() -> void:
	# What happens when we enter this state?
	var anim : String = animation_name if animation_name else "stun"

	# play() alone does nothing if that animation is already playing
	enemy.animation.stop()
	enemy.play_animation(anim)
	duration = enemy.animation.current_animation_length
	timer = 0
	_calc_velocity(blackboard.damage_source)
	blackboard.damage_source = null
	blackboard.can_decide = false
	
	pass

func re_enter() -> void:
	# Hit again while stunned, so start the stun and the knockback over
	enter()


func exit() -> void:
	blackboard.can_decide = true
	# What do we need to clean up when exiting this state?
	pass


func physics_update( _delta : float ) -> void:
	timer += _delta
	enemy.velocity.x = vel_x * (1 - (timer / duration))
	if(timer >= duration):
		blackboard.can_decide = true
	# What physics do we need to influence while in this state?
	pass
	
func _calc_velocity(a : AttackArea) -> void: 
	vel_x = 1
	if(a.global_position.x > enemy.global_position.x):
		vel_x = -1
	vel_x *= knockback_strength
		
	pass
