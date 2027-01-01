class_name PlayerStateTakeDamage extends PlayerState


#region / export variables
@export var move_speed : float = 100
@export var invulnerable_duration : float = 0.5

# How long the player gets pushed back and can't act
@export_range(0.05, 1.0, 0.05, "suffix:s") var knockback_duration : float = 0.2
#endregion


#region / standard variables
var time : float = 1.0
var dir : float = 1.0
#endregion


#region / on-ready variables
@onready var damage_area: DamageArea = %DamageArea
const HURT_SOUND = preload("res://Assets/audio/player/aargh.wav")

#endregion


#what happens when the state is initialized?
func init() -> void:
	damage_area.damage_taken.connect(_on_damage_taken)
	pass


#what happens when we enter this state?
func enter() -> void:
	#Play animation
	player.animation_player.play( "take_damage" )

	time = knockback_duration
	damage_area.make_invulnerable(invulnerable_duration)
	Audio.play_spatial_sound(HURT_SOUND, player.global_position, false, true, 0.4)
	pass


#what happens when we exit this state?
func exit() -> void:
	pass


#what happens when an input is pressed?
func handle_input(_event : InputEvent) -> PlayerState:
	return null


#what happens each process tick of this state?
func process(_delta: float) -> PlayerState:
	time -= _delta
	if(time <= 0):
		# hp is clamped at 0 in player.gd, so it can never be less than 0
		if(player.hp <= 0):
			return death

		# Idle gives the jumps and dash back, so only go there from the ground
		if(player.is_on_floor()):
			return idle

		return fall

	return null


#what happens each physics_process tick of this state?
func physics_process(_delta: float) -> PlayerState:
	player.velocity.x = move_speed * dir
	return null


func _on_damage_taken(attack_area : AttackArea) -> void:
	if(player.current_state == death):
		return

	player.change_state(self)

	# Direction goes left
	if(attack_area.global_position.x < player.global_position.x):
		dir = 1.0
	else:
		dir = -1.0

	pass
