@icon("res://Assets/icons/damage_area.svg")
class_name DamageArea extends Area2D

signal damage_taken(attack_area)
signal hit_landed(damage_area : DamageArea)
#region / export variables
@export var audio : AudioStream
#endregion


#region / standard variables
# True for a short time after a hit, so nothing can hit twice in a row
var _invulnerable : bool = false

# Counts down the current invulnerability
var _invulnerable_timer : SceneTreeTimer

# The player's reflect barrier, which sets this itself. Empty on everything else
var barrier : RewindArea
#endregion


func take_damage(attack_area : AttackArea) -> bool:
	if(_invulnerable):
		return false

	# Reflected instead of hurt
	if(barrier && barrier.blocks(attack_area)):
		return false

	damage_taken.emit(attack_area)

	if(audio):
		Audio.play_spatial_sound(audio,global_position)

	pass
	
	return true


func make_invulnerable(duration : float = 1.0) -> void:
	if(_invulnerable && _invulnerable_timer):
		# The one already running lasts longer, so a dash can't cut it short
		if(_invulnerable_timer.time_left >= duration):
			return

		_invulnerable_timer.timeout.disconnect(_end_invulnerable)

	_invulnerable = true

	# Hits arrive in the middle of a physics step, so wait until it ends
	# before turning the area off
	set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)

	# false = the timer stops while the game is paused
	_invulnerable_timer = get_tree().create_timer(duration, false)
	_invulnerable_timer.timeout.connect(_end_invulnerable)


func _end_invulnerable() -> void:
	_invulnerable = false
	# Turning the area back on makes hazards notice it again, so standing
	# in spikes keeps hurting
	process_mode = Node.PROCESS_MODE_INHERIT
	

func _on_body_entered(body : Node2D) -> void:
	if(body is DamageArea):
		if(body.take_damage(self)):
			hit_landed.emit(body)
			print("landed on ", body.get_parent().name)
	
