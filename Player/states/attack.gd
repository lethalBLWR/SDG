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
	#Play animation
	do_attack()
	player.animation_player.animation_finished.connect(_on_animation_finished)


#what happens when we exit this state?
func exit() -> void:
	timer = 0
	combo = 0
	rewind_queued = false

	player.animation_player.animation_finished.disconnect(_on_animation_finished)

	next_state = null
	attack_sprite_2d.visible = false
	pass


#what happens when an input is pressed?
func handle_input(_event : InputEvent) -> PlayerState:
	if(_event.is_action_pressed("attack")):
		timer = combo_time_window

	if(_event.is_action_pressed("rewind") && rewind.can_enter()):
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
	return next_state


#what happens each physics_process tick of this state?
func physics_process(_delta: float) -> PlayerState:
	player.reset_air_moves()

	# Just jumped off a wall, see jump.gd. The swing still goes the way the player is holding
	player.velocity.x = wall_jump.get_air_speed(player.direction.x * (player.move_speed - 50))

	return null


func do_attack() -> void:
	# Turn around first, so the body, sword and attack area all face the right way
	player.face_attack_direction()

	var anim_name : String = "attack"

	# Use "attack_2" for the second swing once that animation exists
	if(combo > 0 && player.animation_player.has_animation("attack_2")):
		anim_name = "attack_2"

	var weapon : WeaponData = player.weapons.start_swing()

	# The player's speed and the weapon's speed together
	var swing_speed : float = player.attack_speed * weapon.swing_speed

	attack_sprite_2d.visible = true
	player.animation_player.play(anim_name, -1, swing_speed)

	# A faster swing is also a shorter wait until the next one
	cooldown = player.animation_player.current_animation_length / swing_speed

	#Activate attack area + activate audio
	player.attack_area.activate()
	Audio.play_spatial_sound(AUDIO_ATTACK, player.global_position, false, true, 0.75)
	pass


func _end_attack() -> void:
	if(rewind_queued):
		cooldown = 0
		next_state = rewind
	elif(timer > 0):
		combo = wrapi(combo + 1, 0, 2)
		do_attack()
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


func _on_animation_finished(_anim_name : String) -> void:
	_end_attack()
	pass
