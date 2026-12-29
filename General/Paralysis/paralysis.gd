class_name Paralysis extends Node
# Makes an enemy take extra damage for a while. Every stack adds more damage and more time.
# There is one timer for all the stacks, and they all end together when it runs out.
# DamageArea makes one of these the first time it gets paralyzed


#region / constant variables
# 0.5 = 50% more damage for each stack
const DAMAGE_PER_STACK : float = 0.5

# The most extra damage an enemy can take, no matter how many stacks. 1.5 = 150% more
const MAX_EXTRA_DAMAGE : float = 1.5

# Seconds each stack adds to the timer
const TIME_PER_STACK : float = 2.0

# The timer can never go above this, so fast attacks can't keep adding time forever
const MAX_TIME : float = 10.0
#endregion


#region / standard variables
var stacks : int = 0
var time_left : float = 0.0
#endregion


func _init() -> void:
	# DamageArea turns itself off while invulnerable, and this has to keep counting
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _physics_process(delta : float) -> void:
	if(stacks == 0):
		return

	time_left -= delta
	if(time_left <= 0):
		stop()


func add_stacks(amount : int) -> void:
	stacks += amount
	time_left = minf(time_left + TIME_PER_STACK * amount, MAX_TIME)


func stop() -> void:
	stacks = 0
	time_left = 0.0


# 1 = normal damage, 2.5 = the cap
func get_damage_multiplier() -> float:
	return 1.0 + minf(stacks * DAMAGE_PER_STACK, MAX_EXTRA_DAMAGE)
