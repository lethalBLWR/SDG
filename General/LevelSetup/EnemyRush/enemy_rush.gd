class_name EnemyRush extends Node2D
# Sends waves of enemies at the player. The next wave starts once every enemy is defeated,
# and after the last one it opens the exit.
#
# How to use it: add enemy_rush.tscn to a level, fill in Waves, and give it these children:
#  - Marker2D nodes, the spots where enemies can appear. Put them just above the floor
#  - Door nodes (optional), which open when the rush is finished. They don't need a Switch.
#    A Door with Is Bridge on does the opposite: it shuts behind the player when the rush
#    starts, and opens again at the end
#  - An Area2D (optional). The rush then waits until the player walks into it


signal finished


#region / constant variables
const BANNER_FADE_TIME : float = 0.3
const BANNER_TIME : float = 1.0

# The door behind the player has to shut before they can run back out
const LOCK_SPEED : float = 4.0
#endregion


#region / export variables
@export var title : String = "Enemy Rush"
@export var waves : Array[EnemyWave] = []

# Once beaten, the doors stay open and the enemies don't come back
@export var stays_cleared : bool = false

# Beating it turns on a light of the ThreeWayDoor. Boss is the one that opens the door
@export_enum("none", "reflect", "dash", "jump", "boss") var finishes_challenge : String = "none"

@export_group("Pacing")
# Before the first wave, so the player can look around
@export_range(0.0, 20.0, 0.1, "suffix:s") var start_delay : float = 2.0
@export_range(0.0, 20.0, 0.1, "suffix:s") var time_between_waves : float = 2.5

@export_group("Difficulty")
# How much hp the player gets back after each wave. Enemies never drop hearts
@export_range(0.0, 100.0, 1.0, "suffix:hp") var heal_after_wave : float = 5.0

# Enemies never appear closer to the player than this
@export_range(0.0, 2000.0, 10.0, "suffix:px") var min_spawn_distance : float = 400.0
#endregion


#region / standard variables
# 0 = the first wave hasn't started yet
var wave_number : int = 0
var enemies_left : int = 0

var spawn_points : Array[Marker2D] = []
var last_point : Marker2D
var start_area : Area2D
var banner_tween : Tween
#endregion


#region / on-ready variables
@onready var status_label: Label = %StatusLabel
@onready var banner_label: Label = %BannerLabel
#endregion


func _ready() -> void:
	banner_label.modulate.a = 0.0
	status_label.text = title

	for c in get_children():
		if(c is Marker2D):
			spawn_points.append(c)
		elif(c is Area2D):
			start_area = c

	if(stays_cleared && SaveManager.persistent_data.get(unique_name(), "") == "cleared"):
		status_label.text = ""
		open_doors_at_once()
		return

	if(waves.is_empty() || spawn_points.is_empty()):
		push_warning("EnemyRush needs at least one wave and one Marker2D child")
		return

	if(start_area):
		status_label.text = ""
		start_area.body_entered.connect(_on_start_area_entered)
		return

	wait_for_wave(start_delay)


#region // Starting and finishing
func _on_start_area_entered(body : Node2D) -> void:
	if(body is not Player):
		return

	start_area.body_entered.disconnect(_on_start_area_entered)
	status_label.text = title

	for c in get_children():
		if(c is Door && c.is_bridge):
			c.open(LOCK_SPEED)

	wait_for_wave(start_delay)


func open_doors() -> void:
	for c in get_children():
		if(c is not Door):
			continue

		if(c.is_bridge):
			c.close()
		else:
			c.open()


# The doors behind the player start open, so only the others have to change
func open_doors_at_once() -> void:
	for c in get_children():
		if(c is Door && !c.is_bridge):
			c.open_at_once()


# Builds an ID like "uid://abc123/EnemyRush", so the save file can tell rushes apart.
# Renaming or re-parenting a rush gives it a new ID
func unique_name() -> String:
	return ResourceUID.path_to_uid(owner.scene_file_path) + "/" + str(owner.get_path_to(self))
#endregion


#region // Waves
# A tween and not a timer, because it stops by itself when the player leaves the level
func wait_for_wave(delay : float) -> void:
	var tween : Tween = create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(start_wave)


func start_wave() -> void:
	var wave : EnemyWave = waves[wave_number]
	wave_number += 1

	# Counted before they appear, so beating the first one early doesn't end the wave
	enemies_left = wave.enemies.size()
	update_status()
	show_banner("Wave %d" % wave_number)

	# An empty wave has nobody to defeat
	if(enemies_left == 0):
		end_wave()
		return

	var tween : Tween = create_tween()
	for enemy_scene in wave.enemies:
		tween.tween_interval(maxf(wave.time_between, 0.01))
		tween.tween_callback(spawn_enemy.bind(enemy_scene))


func _on_enemy_killed() -> void:
	enemies_left -= 1
	update_status()

	if(enemies_left <= 0):
		end_wave()


func end_wave() -> void:
	var player : Player = get_living_player()

	# The player and the last enemy defeated each other
	if(player == null):
		return

	if(wave_number >= waves.size()):
		finish(player)
		return

	Messages.player_healed.emit(heal_after_wave)
	wait_for_wave(time_between_waves)


func finish(player : Player) -> void:
	# The next rush starts with full hp, so every room is as hard as it is meant to be
	player.hp = player.max_hp

	status_label.text = title
	show_banner("Rush Complete!")

	open_doors()

	# Kept in the save file the next time the player uses a save point
	if(stays_cleared):
		SaveManager.persistent_data[unique_name()] = "cleared"
		fade_status()

	if(finishes_challenge != "none"):
		SaveManager.finish_challenge(finishes_challenge)

	finished.emit()
#endregion


#region // Spawning
func spawn_enemy(enemy_scene : PackedScene) -> void:
	var player : Player = get_living_player()
	if(player == null):
		return

	var point : Marker2D = pick_spawn_point(player)
	last_point = point

	var enemy : Enemy = enemy_scene.instantiate()
	enemy.face_left_on_start = player.global_position.x < point.global_position.x
	enemy.was_killed.connect(_on_enemy_killed)

	# A sibling and not a child, so the enemy and its coins are a part of the level
	add_sibling(enemy)
	enemy.global_position = point.global_position

	VisualEffects.hit_dust(point.global_position)
	hunt_player(enemy, player)


# A random spot that isn't too close to the player, and not the same one twice in a row
func pick_spawn_point(player : Player) -> Marker2D:
	var choices : Array[Marker2D] = []
	var furthest : Marker2D = spawn_points[0]

	for point in spawn_points:
		var distance : float = point.global_position.distance_to(player.global_position)

		if(distance > furthest.global_position.distance_to(player.global_position)):
			furthest = point

		if(distance >= min_spawn_distance && point != last_point):
			choices.append(point)

	# Every spot is too close, so use the best one
	if(choices.is_empty()):
		return furthest

	return choices.pick_random()


# Enemies in a rush always know where the player is, so nobody has to go looking for them
func hunt_player(enemy : Enemy, player : Player) -> void:
	enemy.blackboard.target = player

	for sensor in enemy.find_children("*", "PlayerSensor"):
		sensor.lose_range = INF
		sensor.blocked_by_walls = false


func get_living_player() -> Player:
	var player : Player = get_tree().get_first_node_in_group("Player")
	if(player == null || player.hp <= 0):
		return null

	return player
#endregion


#region // Text
func update_status() -> void:
	status_label.text = "%s    Wave %d/%d    %d left" % [title, wave_number, waves.size(), enemies_left]


# The player may stay in the level for a while, so don't leave the title on the screen
func fade_status() -> void:
	var tween : Tween = create_tween()
	tween.tween_interval(BANNER_TIME)
	tween.tween_property(status_label, "modulate:a", 0.0, BANNER_FADE_TIME)


func show_banner(new_text : String) -> void:
	if(banner_tween):
		banner_tween.kill()

	banner_label.text = new_text
	banner_tween = create_tween()
	banner_tween.tween_property(banner_label, "modulate:a", 1.0, BANNER_FADE_TIME)
	banner_tween.tween_interval(BANNER_TIME)
	banner_tween.tween_property(banner_label, "modulate:a", 0.0, BANNER_FADE_TIME)
#endregion
