@icon("res://Assets/icons/state_machine.svg")
class_name EnemyStateMachine extends Node


var enemy : Enemy
var blackboard : Blackboard
var states : Array[ EnemyState ]
var current_state : EnemyState :
	get():
		return states.front()
var prev_state : EnemyState :
	get():
		return states.get( 1 )


func setup( e : Enemy, b : Blackboard ) -> void:
	blackboard = b
	enemy = e
	for c in get_children():
		if(c is EnemyState):
			c.enemy = e
			c.blackboard = b
			c.state_machine = self
			states.append( c )

	# After the loop, so only the first state is entered, and only once
	if(current_state):
		current_state.enter()
	pass
	
	
func change_state( new_state : EnemyState ) -> void:
	if(!new_state):
		return
	
	if(new_state == current_state):
		current_state.re_enter()
		return
	
	if(current_state):
		current_state.exit()
	
	states.push_front( new_state )
	current_state.enter()
	
	if(enemy):
		enemy.decision_engine.current_state = new_state
	states.resize( 2 )
	pass


# Called by the enemy every physics frame. Only the current state runs
func physics_update( delta : float ) -> void:
	if(current_state):
		current_state.physics_update( delta )
