@icon("res://Assets/icons/decision_engine.svg")
class_name DecisionEngine extends Node


var enemy : Enemy
var current_state : EnemyState
var blackboard : Blackboard


func _ready() -> void:
	while(!enemy):
		await get_tree().process_frame

	if(enemy.face_left_on_start):
		enemy.change_dir(-1.0)
	else:
		enemy.change_dir(1.0)



func decide() -> EnemyState:
	# Decisions & conditions/checks go here
	return null
