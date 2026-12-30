@icon("res://Assets/icons/damage_area.svg")
class_name DamageArea extends Area2D

signal damage_taken(attack_area)

# Everything the player's rewind can lock on to (see rewind_area.gd)
const TARGET_GROUP : StringName = &"rewind_targets"


#region / export variables
@export var audio : AudioStream

# Hitting this gives the player sand or ephemera. Turn it on for enemies, and leave it
# off for objects like cannons, walls and pickups. Those can't be paralyzed either
@export var gives_resources : bool = false

# Turn off for things on the Enemy layer that rewound shots shouldn't lock on to
@export var can_be_locked_on : bool = true
#endregion


#region / standard variables
# True for a short time after a hit, so nothing can hit twice in a row
var _invulnerable : bool = false

# Counts down the current invulnerability
var _invulnerable_timer : SceneTreeTimer

# The player's reflect barrier, which sets this itself. Empty on everything else
var barrier : RewindArea

# Empty until the first time this gets paralyzed
var paralysis : Paralysis
#endregion


func _ready() -> void:
	# Layer 6 is Enemy, which also has the cannons
	if(can_be_locked_on && get_collision_layer_value(6)):
		add_to_group(TARGET_GROUP)


func take_damage(attack_area : AttackArea) -> bool:
	if(_invulnerable):
		return false

	# Reflected instead of hurt
	if(barrier && barrier.blocks(attack_area)):
		return false

	damage_taken.emit(attack_area)

	if(audio):
		Audio.play_spatial_sound(audio,global_position)

	# After the damage, so only the next hits are stronger
	if(gives_resources && attack_area.paralysis_stacks > 0):
		paralyze(attack_area.paralysis_stacks)

	return true


# How much damage an attack does to this, with the extra from paralysis.
# Enemies should lose this much hp instead of attack_area.damage
func get_damage(attack_area : AttackArea) -> float:
	if(paralysis):
		return attack_area.damage * paralysis.get_damage_multiplier()

	return attack_area.damage


func paralyze(stacks : int) -> void:
	if(!paralysis):
		paralysis = Paralysis.new()
		add_child(paralysis)

	paralysis.add_stacks(stacks)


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
