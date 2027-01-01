class_name ESWalk extends EnemyState

@export var walk_speed : float = 50.0



func enter() -> void:
	# What happens when we enter this state?
	play_state_animation("walk")
	pass


func physics_update( _delta : float ) -> void:
	if(enemy.should_turn_around()):
		enemy.change_dir(-blackboard.dir)
	
	enemy.velocity.x = walk_speed * blackboard.dir 
	# What physics do we need to influence while in this state?
	pass
