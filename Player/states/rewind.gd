class_name PlayerStateRewind extends PlayerState


#region / export variables
# How long the barrier can rewind things
@export_range(0.05, 2.0, 0.05, "suffix:s") var active_time : float = 0.5

# How long the player is slowed down afterwards if the rewind hit nothing
@export_range(0.0, 2.0, 0.05, "suffix:s") var miss_end_lag : float = 0.35

# How fast the player can walk during that. 0 = stands still, 1 = full speed
@export_range(0.0, 1.0, 0.05) var end_lag_speed : float = 0.5
#endregion


#region / standard variables
var time : float = 0.0

# True once something was rewound. No end lag, and the player can attack or dash
var success : bool = false

# True from the button press until the end lag is over
var is_running : bool = false

# True while handing the rewind over to the wall, so exit() doesn't stop it
var keep_running : bool = false

# Attack was pressed too early, so do it as soon as the rewind ends
var attack_queued : bool = false
#endregion


#region / on-ready variables
@onready var rewind_area: RewindArea = %RewindArea
#endregion


#what happens when the state is initialized?
func init() -> void:
	rewind_area.hit_rewindable.connect(_on_hit_rewindable)


# Needs the ability
func can_enter() -> bool:
	return player.rewind


#what happens when we enter this state?
func enter() -> void:
	# Already running if it began on a wall and the player left the wall
	if(!is_running):
		start()


#what happens when we exit this state?
func exit() -> void:
	player.gravity_multiplier = 1.0
	attack_queued = false

	if(keep_running):
		keep_running = false
	else:
		stop()


#what happens when an input is pressed?
func handle_input(_event : InputEvent) -> PlayerState:
	# Attacking and dashing end the rewind, so only once it already worked
	if(success):
		if(_event.is_action_pressed("dash") && player._can_dash()):
			return dash

		if(_event.is_action_pressed("attack")):
			return attack
	elif(_event.is_action_pressed("attack")):
		attack_queued = true

	# Jumping happens inside this state, so the barrier stays up (see attack.gd)
	if(_event.is_action_pressed("jump") && !is_in_end_lag()):
		if(player.is_on_floor()):
			player.jump_count = 0
			player.dash_count = 0
			do_jump()
		elif(player.double_jump):
			# Fell off a ledge: count that as the first jump, same as fall.gd
			player.jump_count = maxi(player.jump_count, 1)
			if(player.jump_count <= 1):
				do_jump()

	# Same short hop rule as jump.gd
	if(_event.is_action_released("jump") && player.velocity.y < 0):
		player.velocity.y *= 0.5

	# Same rule as jump.gd: a new press gives the steering back after a wall jump
	if(_event.is_action_pressed("left") || _event.is_action_pressed("right")):
		wall_jump.cancel_push()

	return next_state


#what happens each process tick of this state?
func process(_delta: float) -> PlayerState:
	update_pose()
	return next_state


#what happens each physics_process tick of this state?
func physics_process(_delta: float) -> PlayerState:
	player.reset_air_moves()

	# Same check as fall.gd. The wall state carries on with this rewind
	if(player.velocity.y >= 0 && wall_jump.can_enter()):
		keep_running = true
		return wall_jump

	if(wall_jump.is_pushing()):
		# Just jumped off a wall, see jump.gd
		player.velocity.x = wall_jump.jump_dir * wall_jump.push_speed
		player.face(wall_jump.jump_dir)
	elif(is_in_end_lag() && player.is_on_floor()):
		player.velocity.x = player.direction.x * player.move_speed * end_lag_speed
	else:
		player.velocity.x = player.direction.x * player.move_speed

	# Fall as fast as in the Fall state, so jumps feel the same
	player.gravity_multiplier = fall.fall_gravity_multiplier if player.velocity.y > 0 else 1.0

	if(!tick(_delta)):
		return next_state

	if(attack_queued && attack.can_enter()):
		return attack

	if(player.is_on_floor()):
		if(player.direction.x != 0):
			return run

		return idle

	return fall


func do_jump() -> void:
	VisualEffects.jump_dust(player.global_position)
	jump.do_jump()


# Placeholder poses until a "rewind" animation exists
func update_pose() -> void:
	if(player.animation_player.has_animation("rewind")):
		player.animation_player.play("rewind")
	elif(!player.is_on_floor()):
		player.animation_player.play("Jump")
		player.animation_player.pause()

		if(player.velocity.y < 0):
			jump.set_jump_frame()
		else:
			fall.set_jump_frame()
	elif(player.velocity.x != 0):
		player.animation_player.play("Run")
	else:
		player.animation_player.play("Idle")


# start(), tick() and stop() are the rewind itself. They are separate from the
# state so wall_jump.gd can use them without letting go of the wall
func start() -> void:
	is_running = true
	time = 0
	success = false

	rewind_area.activate()


# Counts the time. Returns true once the rewind and its end lag are over
func tick(delta : float) -> bool:
	time += delta
	if(time < active_time):
		return false

	rewind_area.deactivate()

	# Missed: wait out the end lag
	if(is_in_end_lag()):
		return false

	is_running = false
	return true


func stop() -> void:
	is_running = false
	rewind_area.deactivate()


# The barrier is gone and it hit nothing, so the player is slowed for a moment
func is_in_end_lag() -> bool:
	return !success && time >= active_time && time < active_time + miss_end_lag


func _on_hit_rewindable() -> void:
	success = true
