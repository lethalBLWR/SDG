class_name PlayerStateWallJump extends PlayerState


#region / export variables
# How far the player is held off the wall, in pixels. This is the gap for the hands
@export var wall_offset : float = 8.0

# Sideways speed of the jump away from the wall, compared to running.
# 1 = as fast as running, 1.5 = half as fast again
@export_range(0.5, 3.0, 0.05) var push_multiplier : float = 1.0

# How long the push lasts before the player can start to steer again
@export_range(0.0, 0.5, 0.01, "seconds") var push_time : float = 0.1

# How long the push takes to fade into the held direction after that, so the speed
# doesn't suddenly change. 0 = switches at once
@export_range(0.0, 1.0, 0.01, "seconds") var blend_time : float = 0.25

# How long after letting go before the player can grab a wall again
@export_range(0.0, 1.0, 0.01, "seconds") var regrab_delay : float = 0.2

@export_group("Slip")
# How long the player hangs still before they start slipping
@export_range(0.0, 10.0, 0.01, "or_greater", "suffix:s") var slip_delay : float = 0.15

# The slip starts as fast as the player was falling, and eases to this speed.
# In pixels per second
@export var slip_speed : float = 220.0

# How quickly it eases to that speed
@export var slip_acceleration : float = 900.0

@export_group("Grab Look")
# These only change how the grab looks, never how the player moves
# How long the sprite takes to settle on the wall. 0 turns the effect off
@export_range(0.0, 0.5, 0.01, "suffix:s") var grab_time : float = 0.15

# How far the sprite sinks when grabbing at full fall speed, in pixels
@export var grab_dip : float = 8.0

# Thinner and taller for a moment, like the hands are taking the player's weight
@export var grab_squash : Vector2 = Vector2(0.9, 1.05)
#endregion


#region / standard variables
# The direction the player will jump in, away from the wall: -1 = left, 1 = right
var jump_dir : float = 1.0

# Counts down the push and then the blend after it, so it starts at both added together
var push_timer : float = 0.0
var regrab_timer : float = 0.0

# True after leaving the wall, until the sprite is turned back to the held direction
var fix_facing : bool = false

# How long the player has been on the wall since the last grab
var wall_time : float = 0.0

# How fast the player was falling when they grabbed the wall. The slip starts with it
var grab_speed : float = 0.0

# True while the player is swinging the sword without leaving the wall
var is_attacking : bool = false

# True while the player is rewinding without leaving the wall
var is_rewinding : bool = false

# Rewind was pressed mid-swing, so do it as soon as the swing ends
var rewind_queued : bool = false
#endregion


# Godot's own _physics_process, not the state's physics_process(), because the
# timers have to count down while the player is in other states (see attack.gd)
func _physics_process(delta: float) -> void:
	push_timer = maxf(push_timer - delta, 0)
	regrab_timer = maxf(regrab_timer - delta, 0)

	# These set their own speed, so nothing of the push should be left after them
	if(push_timer > 0 && (player.is_on_floor()
		|| player.current_state == dash || player.current_state == take_damage)):
		push_timer = 0

	# face() only runs when the held direction changes. The wall turned the player
	# around without that, so turn them back once the push or dash is over
	if(fix_facing && !is_pushing() && player.current_state != dash):
		fix_facing = false
		player.face(player.direction.x)


# The player has to have the ability, and be in the air pressing into a wall
func can_enter() -> bool:
	if(!player.wall_jump || regrab_timer > 0):
		return false

	if(!player.is_on_wall_only()):
		return false

	var normal : Vector2 = player.get_wall_normal()

	# The normal points away from the wall. Close to 1 or -1 means it isn't a slope
	if(absf(normal.x) < 0.9):
		return false

	# Opposite signs = the player is pressing towards the wall
	return player.direction.x * normal.x < 0


#what happens when we enter this state?
func enter() -> void:
	jump_dir = signf(player.get_wall_normal().x)
	fix_facing = false
	push_timer = 0
	wall_time = 0
	is_attacking = false

	# Still going if the player grabbed the wall in the middle of a rewind
	is_rewinding = rewind.is_running
	rewind_queued = false

	# Give the jump, double jump and dash back
	player.jump_count = 0
	player.dash_count = 0

	# Faster falls dip more. Saved before the speed is set to 0
	var dip : float = grab_dip * clampf(player.velocity.y / player.max_fall_velocity, 0.0, 1.0)

	var start_position : Vector2 = player.global_position

	# Saved before the speed is set to 0, so the slip can carry on with it
	grab_speed = maxf(player.velocity.y, 0.0)

	# Stick: no speed and no gravity
	player.velocity = Vector2.ZERO
	player.gravity_multiplier = 0.0

	# Make room for the hands. move_and_collide() stops early if something is in
	# the way, so a narrow gap can't push the player into the other wall
	player.move_and_collide(Vector2(wall_offset * jump_dir, 0))
	player.face(jump_dir)

	# The body just moved off the wall in one frame. Start the sprite where it
	# was before that and let it ease over
	player.sprite.wall_grab(start_position - player.global_position, dip, grab_squash, grab_time)
	play_wall_pose()


#what happens when we exit this state?
func exit() -> void:
	# enter() turned gravity off, so turn it back on
	player.gravity_multiplier = 1.0
	regrab_timer = regrab_delay
	fix_facing = true

	# Jumping, dashing or getting hit mid-swing cancels the attack
	if(is_attacking):
		is_attacking = false
		attack.attack_sprite_2d.visible = false

	if(is_rewinding):
		is_rewinding = false
		rewind.stop()


#what happens when an input is pressed?
func handle_input(_event : InputEvent) -> PlayerState:
	# Missed a rewind: stuck until the end lag is over
	if(is_rewinding && rewind.is_in_end_lag()):
		return next_state

	if(_event.is_action_pressed("jump")):
		# jump.gd does the jump itself and reads the push from here
		push_timer = push_time + blend_time
		if(is_rewinding):
			# Keep the barrier up: do the jump now, and let the Rewind state go on
			rewind.do_jump()
			return leave_to_rewind()

		return jump

	# Dashing and attacking are only allowed once the rewind worked
	var can_act : bool = !is_rewinding || rewind.success
	if(_event.is_action_pressed("dash") && can_act && player._can_dash()):
		return dash

	# Swing without leaving this state, so the hands keep holding on.
	# attack.can_enter() is the same cooldown check a normal attack uses
	if(_event.is_action_pressed("attack") && can_act && attack.can_enter()):
		is_attacking = true
		attack.do_attack()

		# do_attack() turns towards the held direction, which is the wall
		player.face(jump_dir)

	# Rewind without letting go, or right after the swing if there is one
	if(_event.is_action_pressed("rewind") && rewind.can_enter() && !is_rewinding):
		if(is_attacking):
			rewind_queued = true
		else:
			start_rewind()

	# Let go of the wall
	if(_event.is_action_pressed("down")):
		if(is_rewinding):
			return leave_to_rewind()

		return fall

	return next_state


#what happens each process tick of this state?
func process(_delta: float) -> PlayerState:
	# Pressing left or right turns the player, so keep them facing the jump
	player.face(jump_dir)

	# The swing is over, so go back to holding on
	if(is_attacking && attack.cooldown <= 0):
		is_attacking = false
		attack.attack_sprite_2d.visible = false
		play_wall_pose()
		if(rewind_queued):
			start_rewind()

	return next_state


#what happens each physics_process tick of this state?
func physics_process(_delta: float) -> PlayerState:
	# Slipped to the ground or off the wall mid-rewind
	if(is_rewinding && (player.is_on_floor() || !is_wall_there())):
		return leave_to_rewind()

	# Slipped all the way down to the ground
	if(player.is_on_floor()):
		return idle

	# The wall is gone: slipped past the bottom of it, or it got destroyed
	if(!is_wall_there()):
		return fall

	# Pressing away from the wall lets go of it. Same signs = same direction
	if(player.direction.x * jump_dir > 0):
		if(!is_rewinding):
			return fall

		if(!rewind.is_in_end_lag()):
			return leave_to_rewind()

	if(is_rewinding && rewind.tick(_delta)):
		is_rewinding = false

	var was_slipping : bool = is_slipping()
	wall_time += _delta
	player.velocity.x = 0

	if(is_slipping()):
		# The first frame of the slip gets the fall speed back
		if(!was_slipping):
			player.velocity.y = grab_speed

		player.velocity.y = move_toward(player.velocity.y, slip_speed, slip_acceleration * _delta)
	else:
		player.velocity.y = 0

	return next_state


func start_rewind() -> void:
	rewind_queued = false
	is_rewinding = true
	rewind.start()


# Leaves the wall while the rewind keeps going in the Rewind state.
# is_rewinding is set to false first, so exit() doesn't stop it
func leave_to_rewind() -> PlayerState:
	is_rewinding = false
	return rewind


func play_wall_pose() -> void:
	# Placeholder pose (peak of the jump) until a "wall_jump" animation exists
	if(player.animation_player.has_animation("wall_jump")):
		player.animation_player.play("wall_jump")
	else:
		player.animation_player.play("Jump")
		player.animation_player.pause()
		player.animation_player.seek(1.0, true)


# True once the player has been on the wall for too long
func is_slipping() -> bool:
	return wall_time >= slip_delay


# Checks if moving back towards the wall would hit it, without actually moving
func is_wall_there() -> bool:
	var reach : float = wall_offset + 4.0
	return player.test_move(player.global_transform, Vector2(-jump_dir * reach, 0))


# True right after a wall jump, while the player can't steer yet. Used by jump.gd
func is_pushing() -> bool:
	return push_timer > blend_time


# The sideways speed in the air. Every state the player can be in after a wall jump uses
# this. held_speed = the speed the player would have from the buttons alone
func get_air_speed(held_speed : float) -> float:
	if(push_timer <= 0):
		return held_speed

	var push_speed : float = jump_dir * player.move_speed * push_multiplier
	if(is_pushing()):
		return push_speed

	# 1 = only the push, 0 = only the held direction
	return lerpf(held_speed, push_speed, push_timer / blend_time)


# Skips to the blend, so the player steers sooner without losing the speed. Used by jump.gd
func cancel_push() -> void:
	push_timer = minf(push_timer, blend_time)
