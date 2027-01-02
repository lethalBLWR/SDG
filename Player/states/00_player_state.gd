@icon("res://Player/states/state.svg")
class_name PlayerState extends Node


#region / standard variables
var player : Player
var next_state : PlayerState
#endregion


#region / on-ready variables
# reference to all other states
@onready var idle: PlayerStateIdle = %Idle
@onready var run: PlayerStateRun = %Run
@onready var jump: PlayerStateJump = %Jump
@onready var fall: PlayerStateFall = %Fall
@onready var post_fall: PlayerStatePostFall = %PostFall
@onready var ground: PlayerStateGround = %Ground
@onready var attack: PlayerStateAttack = %Attack
@onready var take_damage : PlayerStateTakeDamage = %TakeDamage
@onready var death : PlayerStateDeath = %Death
@onready var dash : PlayerStateDash = %Dash
@onready var wall_jump : PlayerStateWallJump = %WallJump
@onready var rewind : PlayerStateRewind = %Rewind
#endregion


#what happens when the state is initialized?
func init() -> void:
	pass


# Can the player switch into this state right now? States can override this
func can_enter() -> bool:
	return true


#what happens when we enter this state?
func enter() -> void:
	pass


#what happens when we exit this state?
func exit() -> void:
	pass


#what happens when an input is pressed?
func handle_input(_event : InputEvent) -> PlayerState:
	return next_state


# Dash, attack and rewind work the same way in every state where the player is free to act.
# Returns the state that was asked for, or null if it was another button
func get_action_state(event : InputEvent) -> PlayerState:
	if(event.is_action_pressed("dash") && player._can_dash()):
		return dash

	if(event.is_action_pressed("attack")):
		return attack

	if(event.is_action_pressed("rewind")):
		return rewind

	return null


#what happens each process tick of this state?
func process(_delta: float) -> PlayerState:
	return next_state


#what happens each physics_process tick of this state?
func physics_process(_delta: float) -> PlayerState:
	return next_state
