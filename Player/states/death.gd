class_name PlayerStateDeath extends PlayerState


#region / constant variables
const DEATH_AUDIO = preload("res://Assets/audio/player/death.wav")
#endregion


#what happens when the state is initialized?
func init() -> void:
	pass


#what happens when we enter this state?
func enter() -> void:
	# Freeze the player where they died: no movement, no gravity, no turning around.
	# The AnimationPlayer is its own node, so the animation still plays
	player.velocity = Vector2.ZERO
	player.set_physics_process(false)
	player.set_process(false)

	#Play animation
	player.animation_player.play("death")

	Audio.play_spatial_sound(DEATH_AUDIO, player.global_position, false, true, 0.75)
	Audio.stop_music()

	await player.animation_player.animation_finished

	# A save was loaded before the animation ended, so the player is alive again
	if(player.current_state != self):
		return

	PlayerHud.show_game_over()


#what happens when we exit this state?
func exit() -> void:
	# revive() leaves this state after a save is loaded, so unfreeze the player
	player.set_physics_process(true)
	player.set_process(true)


#what happens when an input is pressed?
func handle_input(_event : InputEvent) -> PlayerState:
	return null


#what happens each process tick of this state?
func process(_delta: float) -> PlayerState:
	return null


#what happens each physics_process tick of this state?
func physics_process(_delta: float) -> PlayerState:
	return null
