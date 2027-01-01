@icon("res://Assets/icons/player_sensor.svg")
class_name PlayerSensor extends Area2D
# Looks for the player, and tells the enemy through its blackboard (target and
# distance_to_target). Add it as a child of an Enemy, about where its eyes are


#region / constant variables
# The player's position is at their feet, so look this much higher
const PLAYER_CENTER : Vector2 = Vector2(0, -59)
signal player_entered
signal player_exited 
signal started_searching 
#endregion


#region / export variables
# Notices the player when they get this close
@export_range(0.0, 2000.0, 10.0, "or_greater", "suffix:px") var sight_range : float = 400.0

# Forgets the player when they get this far away. Keep it higher than Sight Range
@export_range(0.0, 3000.0, 10.0, "or_greater", "suffix:px") var lose_range : float = 650.0

# Keeps chasing for this long after the player hides behind a wall
@export_range(0.0, 10.0, 0.1, "suffix:s") var memory_time : float = 1.5

# Off = sees the player through walls
@export var blocked_by_walls : bool = true
@export var search_duration : float = 2.0
@export var use_audio_sensor : bool = true
@export var audio_detect_dist : float = 256.0
@export var min_audio_sense : float = 0.5
#endregion


#region / standard variables
var enemy : Enemy
var memory_left : float = 0.0
var timer : float 

#endregion


func _ready() -> void:
	set_collision_mask_value(1, false)
	set_collision_layer_value(1, false)
	
	if(owner is Enemy):
		enemy = owner
		set_collision_mask_value(5, true)
		Audio.player_made_sound.connect(_on_player_sound)
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)
		enemy.direction_changed.connect(_on_direction_changed)
	else:
		set_physics_process(false)


func _on_body_entered(n : Node2D) -> void: 
	started_searching.emit()
	player_entered.emit()
	enemy.blackboard.target = n
	timer = 0
	pass

func _on_body_exited(n : Node2D) -> void: 
	player_exited.emit()
	timer = search_duration
	
	pass

func _on_direction_changed(dir : float) -> void: 
	if(dir < 0): 
		scale.x = -1
	elif(dir > 0):
		scale.x = 1
	pass
	
	

func _physics_process(delta : float) -> void:
	if(timer > 0):
		timer -= delta
		if(timer <= 0):
			player_exited.emit()
			enemy.blackboard.target = null
		
	var blackboard : Blackboard = enemy.blackboard
	var player : Player = get_tree().get_first_node_in_group("Player")

	if(player == null || player.hp <= 0):
		blackboard.target = null
	elif(can_see(player)):
		blackboard.target = player
		memory_left = memory_time
	elif(blackboard.target):
		# Hidden or too far away, so forget them after a while
		memory_left -= delta
		if(memory_left <= 0):
			blackboard.target = null

	blackboard.update_distance_to_target(enemy.global_position)


func can_see(player : Player) -> bool:
	var spot : Vector2 = player.global_position + PLAYER_CENTER
	var max_distance : float = lose_range if enemy.blackboard.target else sight_range

	if(global_position.distance_to(spot) > max_distance):
		return false

	if(!blocked_by_walls):
		return true

	# Layer 1 is Ground. An empty result means there is no wall in the way
	var ray := PhysicsRayQueryParameters2D.create(global_position, spot, 1)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func _on_player_sound(pos : Vector2, volume : float) -> void: 
	print("Player made sound at ", pos, " ", volume)
	pass
