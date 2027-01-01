@icon("res://Assets/icons/player_sensor.svg")
class_name PlayerSensor extends Area2D
# Looks and listens for the player, and tells the enemy through its blackboard.
# Seeing the player sets target. Hearing them sets is_searching and sound_position.
# Add it as a child of an Enemy, about where its eyes are, and give it a CollisionPolygon2D.
# That shape is what the enemy can see. Draw it facing right, it turns with the enemy


signal player_entered
signal player_exited 
signal started_searching 


#region / constant variables
# The player's position is at their feet, so look this much higher
const PLAYER_CENTER : Vector2 = Vector2(0, -59)
#endregion


#region / export variables
@export_group("Sight")
# Once it has seen the player, it forgets them when they get this far away
@export_range(0.0, 3000.0, 10.0, "or_greater", "suffix:px") var lose_range : float = 650.0

# Keeps chasing for this long after the player hides behind a wall
@export_range(0.0, 10.0, 0.1, "suffix:s") var memory_time : float = 1.5

# Off = sees the player through walls
@export var blocked_by_walls : bool = true

@export_group("Hearing")
@export var use_audio_sensor : bool = true

# Looks around for this long once it gets to where the sound was
@export var search_duration : float = 2.0

# Nothing further away than this is ever heard
@export var audio_detect_dist : float = 450.0

# Sounds get quieter with distance, and below this they aren't heard. Lower = better ears
@export var min_audio_sense : float = 0.25
#endregion


#region / standard variables
var enemy : Enemy
var memory_left : float = 0.0
var search_left : float = 0.0

# Inside the sight shape. There could still be a wall in the way
var player_in_shape : bool = false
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
	if(n is Player):
		player_in_shape = true


func _on_body_exited(n : Node2D) -> void: 
	if(n is Player):
		player_in_shape = false


func _on_direction_changed(dir : float) -> void: 
	if(dir < 0): 
		scale.x = -1
	elif(dir > 0):
		scale.x = 1


func _physics_process(delta : float) -> void:
	var blackboard : Blackboard = enemy.blackboard
	var player : Player = get_tree().get_first_node_in_group("Player")

	if(player == null || player.hp <= 0):
		forget_player()
		blackboard.is_searching = false
	elif(can_see(player)):
		notice_player(player)
	elif(blackboard.target):
		# Hidden or too far away, so forget them after a while
		memory_left -= delta
		if(memory_left <= 0):
			forget_player()

	# Only counts while standing still, so it always has time to walk to the sound first.
	# That also ends the search if an edge or a wall is in the way
	if(blackboard.is_searching && is_zero_approx(enemy.velocity.x)):
		search_left -= delta
		if(search_left <= 0):
			blackboard.is_searching = false

	blackboard.update_distance_to_target(enemy.global_position)


func notice_player(player : Player) -> void:
	memory_left = memory_time
	enemy.blackboard.is_searching = false

	if(!enemy.blackboard.target):
		enemy.blackboard.target = player
		player_entered.emit()


func forget_player() -> void:
	if(enemy.blackboard.target):
		enemy.blackboard.target = null
		player_exited.emit()


func can_see(player : Player) -> bool:
	var spot : Vector2 = player.global_position + PLAYER_CENTER

	# Has to be in the shape to get noticed. After that only the distance counts, so
	# jumping over the enemy doesn't make it forget the player
	if(enemy.blackboard.target):
		if(global_position.distance_to(spot) > lose_range):
			return false
	elif(!player_in_shape):
		return false

	if(!blocked_by_walls):
		return true

	# Layer 1 is Ground. An empty result means there is no wall in the way
	var ray := PhysicsRayQueryParameters2D.create(global_position, spot, 1)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func _on_player_sound(pos : Vector2, volume : float) -> void: 
	# Already knows where the player is
	if(!use_audio_sensor || enemy.blackboard.target):
		return

	# Full volume right next to the enemy, and 0 at audio_detect_dist
	var sound_distance : float = global_position.distance_to(pos)
	var perceived_vol : float = volume * clampf(1 - (sound_distance / audio_detect_dist), 0.0, 1.0)
	if(perceived_vol < min_audio_sense):
		return

	search_left = search_duration
	enemy.blackboard.sound_position = pos
	enemy.blackboard.is_searching = true
	started_searching.emit()
