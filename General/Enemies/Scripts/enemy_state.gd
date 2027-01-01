@icon("res://Player/states/state.svg")
class_name EnemyState extends Node

@export var animation_name : String

var state_machine : EnemyStateMachine
var enemy : Enemy
var blackboard : Blackboard

func enter() -> void: 
	pass
	
	
func re_enter() -> void: 
	pass
	
	
func exit() -> void: 
	pass
	
	
func physics_update( _delta : float ) -> void:
	pass


# The Animation Name from the Inspector, or default_name if that is empty
func get_animation(default_name : String) -> String:
	if(animation_name.is_empty()):
		return default_name

	return animation_name


func play_state_animation(default_name : String) -> void:
	enemy.play_animation(get_animation(default_name))


# The way a hit pushes the enemy: -1 = left, 1 = right
func get_knockback_dir(a : AttackArea) -> float:
	var hit_from : float = a.global_position.x

	# Its own attack was reflected. That one sits on top of the enemy, so push it away from
	# the player instead
	if(blackboard.target && enemy.is_ancestor_of(a)):
		hit_from = blackboard.target.global_position.x

	if(hit_from > enemy.global_position.x):
		return -1.0

	return 1.0
