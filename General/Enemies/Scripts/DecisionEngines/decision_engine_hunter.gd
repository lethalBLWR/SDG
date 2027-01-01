class_name DecisionEngineHunter extends DecisionEngine
# For enemies that walk on the ground: they walk around until they see the player, then
# chase and attack. Needs a PlayerSensor in the enemy.
# Leave a state empty if the enemy doesn't have it


#region / export variables
@export var walk_state : ESWalk
@export var idle_state : ESIdle
@export var chase_state : ESChase
@export var stun_state : ESStun
@export var death_state : ESDeath

# Off = hits only make it flash, and never stop its attacks. For big enemies
@export var can_be_stunned : bool = true

# Off = a hit can't cancel an attack that already started, it only makes the enemy flash
@export var can_be_stunned_mid_attack : bool = true
#endregion


#region / standard variables
# How long it has been walking or idling. Only counts without a target
var calm_timer : float = 0.0
var attacks : Array[ESAttack] = []
var flash_tween : Tween
#endregion


func _ready() -> void:
	await super()

	# In the order of the scene tree, so the first one is tried first
	for c in enemy.state_machine.get_children():
		if(c is ESAttack):
			attacks.append(c)


func _physics_process(delta : float) -> void:
	calm_timer += delta


func decide() -> EnemyState:
	if(blackboard.damage_source):
		if(blackboard.health <= 0):
			return death_state

		if(can_be_stunned && (can_be_stunned_mid_attack || current_state is not ESAttack)):
			return stun_state

		blackboard.damage_source = null
		flash()

	if(current_state is ESDeath || !blackboard.can_decide):
		return null

	if(!blackboard.target):
		# Chase also walks to a sound
		if(blackboard.is_searching):
			return chase_state

		return decide_calm()

	# Start with walking the next time it calms down
	calm_timer = 0.0

	for attack in attacks:
		if(attack.can_use()):
			return attack

	return chase_state


# Hasn't seen the player, so take turns between walking and idling
func decide_calm() -> EnemyState:
	if(!idle_state):
		return walk_state

	if(calm_timer >= idle_state.time_between + idle_state.duration):
		calm_timer = 0.0

	if(calm_timer >= idle_state.time_between):
		return idle_state

	return walk_state


# Shows that the hit counted
func flash() -> void:
	if(flash_tween):
		flash_tween.kill()

	enemy.modulate = Color(2, 2, 2)
	flash_tween = create_tween()
	flash_tween.tween_property(enemy, "modulate", Color.WHITE, 0.2)
