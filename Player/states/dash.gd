class_name PlayerStateDash extends PlayerState


#region / constant variables
const DASH_AUDIO = preload("uid://cc546ym8aah2l")
#endregion


#region / export variables
@export var duration : float = 0.25
@export var speed : float = 1200.0
@export var effect_delay : float = 0.03
#endregion


#region / standard variables
var dir : float = 1.0
var time : float = 0.0
var effect_time : float = 0.0

# Rewind was pressed mid-dash, so do it as soon as the dash ends
var rewind_queued : bool = false
#endregion


#region / on-ready variables
@onready var damage_area: DamageArea = %DamageArea
#endregion


#what happens when the state is initialized?
func init() -> void:
	pass


#what happens when we enter this state?
func enter() -> void:
	#Play animation
	player.animation_player.play("dash")
	time = duration
	effect_time = 0.0
	rewind_queued = false

	get_dash_direction()

	# Only protects from objects with a Dashable node. Everything else still hits
	damage_area.is_dashing = true
	Audio.play_spatial_sound(DASH_AUDIO, player.global_position, false, true, 0.75)

	player.gravity_multiplier = 0.0
	player.velocity.y = 0.0
	player.dash_count += 1

	player.sprite.tween_color()


#what happens when we exit this state?
func exit() -> void:
	damage_area.is_dashing = false

	# enter() turned gravity off, so turn it back on
	player.gravity_multiplier = 1.0


#what happens when an input is pressed?
func handle_input(_event : InputEvent) -> PlayerState:
	if(_event.is_action_pressed("attack")):
		return attack

	if(_event.is_action_pressed("rewind") && rewind.can_enter()):
		rewind_queued = true

	if(_event.is_action_pressed("jump") && can_jump()):
		return jump

	if(_event.is_action_pressed("down") && player.can_drop_through()):
		player.drop_through()
		return fall

	return next_state


#what happens each process tick of this state?
func process(_delta: float) -> PlayerState:
	time -= _delta
	if(time <= 0):
		if(rewind_queued):
			return rewind

		if(player.is_on_floor()):
			return idle
		else:
			return fall

	effect_time -= _delta
	if(effect_time < 0):
		effect_time = effect_delay
		player.sprite.ghost()

	return null


#what happens each physics_process tick of this state?
func physics_process(_delta: float) -> PlayerState:
	player.velocity.x = (speed * (time / duration)) * dir

	return next_state


# Without a jump left, pressing jump would only cancel the dash
func can_jump() -> bool:
	if(player.is_on_floor() || player.jump_count == 0):
		return true

	return player.double_jump && player.jump_count <= 1


# flip_h is on when the player faces left (see face() in player.gd)
func get_dash_direction() -> void:
	if(player.sprite.flip_h == true):
		dir = -1.0
	else:
		dir = 1.0
