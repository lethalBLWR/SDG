class_name PlayerStateAttack extends PlayerState


#region / constant variables
const AUDIO_ATTACK = preload("res://Assets/audio/player/whoosh_sword.wav")
#endregion


#region / export variables
# How early attack can be pressed before a swing ends and still start the next one
@export var combo_time_window : float = 0.1
#endregion


#region / standard variables
var timer : float = 0
var combo : int = 0

# Time left in the current swing. Keeps counting after a jump cancels the
# swing, so jumping can't be used to attack faster
var cooldown : float = 0

# Rewind was pressed mid-swing, so do it as soon as the swing ends
var rewind_queued : bool = false

# Waiting to see if attack is tapped or held, for weapons with a hold attack (the halberd)
var is_charging : bool = false

# How long attack has been held since it was last pressed
var held_for : float = 0

# Attack was pressed mid-swing. If it's still held when the swing ends, keep charging
var hold_queued : bool = false

# The step forward of a hold attack. Counts down while the player can't steer
var lunge_timer : float = 0
var lunge_time : float = 0
var lunge_speed : float = 0
#endregion


#region / on-ready variables
@onready var attack_sprite_2d: Sprite2D = %AttackSprite2D
#endregion


#what happens when the state is initialized?
func init() -> void:
	attack_sprite_2d.visible = false
	pass


# Godot's own _process, not the state's process(), because this has to run
# while the player is in other states too
func _process(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0)


func can_enter() -> bool:
	return cooldown <= 0


#what happens when we enter this state?
func enter() -> void:
	held_for = 0
	player.animation_player.animation_finished.connect(_on_animation_finished)
	start_attack()


#what happens when we exit this state?
func exit() -> void:
	timer = 0
	combo = 0
	rewind_queued = false
	is_charging = false
	hold_queued = false
	lunge_timer = 0

	player.animation_player.animation_finished.disconnect(_on_animation_finished)

	next_state = null
	attack_sprite_2d.visible = false
	pass


#what happens when an input is pressed?
func handle_input(_event : InputEvent) -> PlayerState:
	if(_event.is_action_pressed("attack")):
		timer = combo_time_window
		held_for = 0
		hold_queued = true

	if(_event.is_action_pressed("rewind") && rewind.can_enter()):
		# There is no swing to wait for yet
		if(is_charging):
			return rewind

		rewind_queued = true

	if(_event.is_action_pressed("dash") && player._can_dash()):
		return dash

	if(_event.is_action_pressed("jump")):
		# On the ground, jumping cancels the attack
		if(player.is_on_floor()):
			return jump

		# In the air, double jump without leaving Attack, so the swing keeps going
		if(player.double_jump):
			# Fell off a ledge mid-swing: count that as the first jump, same as fall.gd
			if(player.jump_count == 0):
				player.jump_count = 1

			if(player.jump_count <= 1):
				VisualEffects.jump_dust(player.global_position)
				jump.do_jump()

	# Same rule as jump.gd: a new press gives the steering back after a wall jump
	if(_event.is_action_pressed("left") || _event.is_action_pressed("right")):
		wall_jump.cancel_push()

	# Same short hop rule as jump.gd, for when jump is released during an air attack
	if(_event.is_action_released("jump") && player.velocity.y < 0):
		player.velocity.y *= 0.5

	return next_state


#what happens each process tick of this state?
func process(delta: float) -> PlayerState:
	timer -= delta

	if(Input.is_action_pressed("attack")):
		held_for += delta

	if(is_charging):
		update_charge()

	return next_state


#what happens each physics_process tick of this state?
func physics_process(_delta: float) -> PlayerState:
	player.reset_air_moves()

	# Just jumped off a wall, see jump.gd. The swing still goes the way the player is holding
	player.velocity.x = wall_jump.get_air_speed(player.direction.x * (player.move_speed - 50))

	if(lunge_timer > 0):
		# Starts at full speed and slows down until it stops
		player.velocity.x = lunge_speed * lunge_timer / lunge_time
		lunge_timer -= _delta

	return null


# Swings right away, or waits to see if attack is held if the weapon has a hold attack
func start_attack() -> void:
	hold_queued = false

	if(!player.weapons.get_weapon_node_in_hand().has_hold_attack()
		|| !Input.is_action_pressed("attack")):
		do_attack()
		return

	is_charging = true
	player.face_attack_direction()
	player.weapons.show_ready_pose()
	attack_sprite_2d.visible = true


# Let go = the normal swing, held long enough = the hold attack
func update_charge() -> void:
	if(!Input.is_action_pressed("attack")):
		is_charging = false
		do_attack()
	elif(held_for >= player.weapons.get_weapon_node_in_hand().get_hold_time()):
		is_charging = false
		do_attack(true)


# is_held = do the weapon's hold attack. Also used by wall_jump.gd, always as a normal swing
func do_attack(is_held : bool = false) -> void:
	# Turn around first, so the body, sword and attack area all face the right way
	player.face_attack_direction()

	var anim_name : String = "attack"

	# Use "attack_2" for the second swing once that animation exists
	if(combo > 0 && player.animation_player.has_animation("attack_2")):
		anim_name = "attack_2"

	player.weapons.start_swing(is_held)
	var swing_speed : float = player.weapons.get_swing_speed()

	attack_sprite_2d.visible = true
	player.animation_player.play(anim_name, -1, swing_speed)

	# A faster swing is also a shorter wait until the next one
	cooldown = player.animation_player.current_animation_length / swing_speed

	start_lunge()

	#Activate attack area + activate audio
	player.attack_area.activate()
	Audio.play_spatial_sound(AUDIO_ATTACK, player.global_position, false, true, 0.75)
	pass


# Only on the ground, so a thrust in the air doesn't change the jump
func start_lunge() -> void:
	lunge_time = player.weapons.swing_weapon.get_lunge_time()
	lunge_timer = 0
	if(lunge_time <= 0 || !player.is_on_floor()):
		return

	# The attack area is flipped when the player looks left
	lunge_timer = lunge_time
	lunge_speed = player.weapons.swing_weapon.get_lunge_speed() * signf(player.attack_area.scale.x)


func _end_attack() -> void:
	if(rewind_queued):
		cooldown = 0
		next_state = rewind
	elif(timer > 0 || is_hold_waiting()):
		combo = wrapi(combo + 1, 0, 2)
		start_attack()
	else:
		# The swing finished on its own, so the next one can start right away
		cooldown = 0
		if(!player.is_on_floor()):
			next_state = fall
		# Idle would stop the player for a frame if they are still moving
		elif(player.direction.x != 0):
			next_state = run
		else:
			next_state = idle

	pass


# Pressed mid-swing and still held, with a weapon that has a hold attack
func is_hold_waiting() -> bool:
	return (hold_queued && Input.is_action_pressed("attack")
		&& player.weapons.get_weapon_node_in_hand().has_hold_attack())


func _on_animation_finished(_anim_name : String) -> void:
	# The jump or landing from before can still end while the player is charging
	if(is_charging):
		return

	_end_attack()
	pass
