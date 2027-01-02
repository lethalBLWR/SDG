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
#  - A RushStart (optional). The rush then waits until the player presses interact on it,
#    and counts down from 3


signal finished


#region / constant variables
const BANNER_FADE_TIME : float = 0.3
const BANNER_TIME : float = 1.0

# How long each number of the countdown stays
const COUNTDOWN_FROM : int = 3
const COUNT_TIME : float = 0.8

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

# Times the fight, and keeps the fastest time. Each room of a run needs another name,
# see rush_run.gd
@export_enum("none", "easy", "medium", "hard") var timed_room : String = "none"

@export_group("Pacing")
# Before the first wave, so the player can look around. Not used with a RushStart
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

# The ones that are in the level right now, and the pits they could be knocked into
var enemies : Array[Enemy] = []
var pits : Array[OutOfBounds] = []

var spawn_points : Array[Marker2D] = []
var last_point : Marker2D
var start_area : Area2D
var start_marker : RushStart
var banner_tween : Tween

# True from the end of the countdown until the last enemy is defeated
var is_timing : bool = false
#endregion


#region / on-ready variables
@onready var status_label: Label = %StatusLabel
@onready var banner_label: Label = %BannerLabel
@onready var time_label: Label = %TimeLabel
@onready var result_label: Label = %ResultLabel
#endregion


func _ready() -> void:
	banner_label.modulate.a = 0.0
	time_label.text = ""
	result_label.text = ""
	status_label.text = title

	for c in get_children():
		if(c is Marker2D):
			spawn_points.append(c)
		elif(c is RushStart):
			start_marker = c
		elif(c is Area2D):
			start_area = c

	if(stays_cleared && SaveManager.persistent_data.get(SaveManager.get_save_id(self), "") == "cleared"):
		status_label.text = ""
		open_doors_at_once()
		return

	if(waves.is_empty() || spawn_points.is_empty()):
		push_warning("EnemyRush needs at least one wave and one Marker2D child")
		return

	for c in owner.find_children("*", "OutOfBounds"):
		pits.append(c)

	if(start_marker):
		start_marker.started.connect(start_countdown)
		return

	if(start_area):
		status_label.text = ""
		start_area.body_entered.connect(_on_start_area_entered)
		return

	wait_for_wave(start_delay)


# Doesn't run while the game is paused, so the pause menu doesn't cost any time
func _process(delta : float) -> void:
	if(!is_timing || get_living_player() == null):
		return

	RushRun.add_time(timed_room, delta)
	update_time()


# An enemy in a pit can't be reached, so without this the wave would never end
func _physics_process(_delta : float) -> void:
	# A copy, because burn_up() removes the enemy from the list
	for enemy in enemies.duplicate():
		for pit in pits:
			if(pit.has_caught(enemy)):
				enemy.burn_up()
				break


#region // Starting and finishing
# 3, 2, 1, and then the timer and the first wave start together
func start_countdown() -> void:
	var tween : Tween = create_tween()

	for i in COUNTDOWN_FROM:
		tween.tween_callback(show_count.bind(COUNTDOWN_FROM - i))
		tween.tween_interval(COUNT_TIME)

	tween.tween_callback(start_timer)
	tween.tween_callback(start_wave)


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


func _on_enemy_killed(enemy : Enemy) -> void:
	enemies.erase(enemy)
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
	stop_timer()

	open_doors()

	# Kept in the save file the next time the player uses a save point
	if(stays_cleared):
		SaveManager.persistent_data[SaveManager.get_save_id(self)] = "cleared"
		fade_status()

	if(finishes_challenge != "none"):
		SaveManager.finish_challenge(finishes_challenge)

	finished.emit()
#endregion


#region // Timer
func start_timer() -> void:
	if(timed_room == "none"):
		return

	RushRun.start_room(timed_room)
	is_timing = true


func stop_timer() -> void:
	if(!is_timing):
		return

	is_timing = false

	var room_time : float = RushRun.get_room_time(timed_room)
	result_label.text = "Time  " + SaveManager.get_time_text(room_time)
	result_label.text += get_record_text(timed_room, room_time)

	if(RushRun.is_last_room(timed_room) && RushRun.is_run_finished()):
		var run_time : float = RushRun.get_run_time()
		result_label.text += "\n\nWhole Run  " + SaveManager.get_time_text(run_time)
		result_label.text += get_record_text(RushRun.WHOLE_RUN, run_time)

	# The result says it all
	time_label.text = ""


# Keeps the time if it is a new record, and returns the line that tells the player
func get_record_text(record : String, new_time : float) -> String:
	if(SaveManager.update_best_rush_time(record, new_time)):
		return "\nNew fastest time!"

	return "\nFastest  " + SaveManager.get_time_text(SaveManager.best_rush_times[record])


func update_time() -> void:
	time_label.text = SaveManager.get_time_text(RushRun.get_room_time(timed_room))

	# The same as the time of the room, until there is more than one
	if(RushRun.room_times.size() > 1):
		time_label.text += "    Run " + SaveManager.get_time_text(RushRun.get_run_time())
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
	enemy.was_killed.connect(_on_enemy_killed.bind(enemy))

	# A sibling and not a child, so the enemy and its coins are a part of the level
	add_sibling(enemy)
	enemy.global_position = point.global_position
	enemy.reset_physics_interpolation()
	enemies.append(enemy)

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


# One number of the countdown. It fades out just before the next one
func show_count(number : int) -> void:
	if(banner_tween):
		banner_tween.kill()

	Audio.ui_focus_change()
	banner_label.text = str(number)
	banner_label.modulate.a = 1.0

	banner_tween = create_tween()
	banner_tween.tween_property(banner_label, "modulate:a", 0.0, COUNT_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)


func show_banner(new_text : String) -> void:
	if(banner_tween):
		banner_tween.kill()

	banner_label.text = new_text
	banner_tween = create_tween()
	banner_tween.tween_property(banner_label, "modulate:a", 1.0, BANNER_FADE_TIME)
	banner_tween.tween_interval(BANNER_TIME)
	banner_tween.tween_property(banner_label, "modulate:a", 0.0, BANNER_FADE_TIME)
#endregion
