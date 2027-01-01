class_name DecisionEngineBat extends DecisionEngine
# For flying enemies: hangs from the ceiling, swoops at the player again and again, and
# flies back home once they are gone. Needs a PlayerSensor in the enemy


#region / export variables
@export var hang_state : ESHang
@export var hover_state : ESHover
@export var swoop_state : ESSwoop
@export var stun_state : ESStun
@export var death_state : ESDeath
#endregion


func _ready() -> void:
	await super()


func decide() -> EnemyState:
	if(blackboard.damage_source):
		if(blackboard.health <= 0):
			return death_state

		return stun_state

	if(current_state is ESDeath || !blackboard.can_decide):
		return null

	hover_state.home = hang_state.home

	# current_state is empty until the first change, and it always starts by hanging
	var is_hanging : bool = current_state == null || current_state == hang_state

	if(!blackboard.target):
		# Hover also flies to a sound
		if(blackboard.is_searching):
			return hover_state

		if(is_hanging || (current_state == hover_state && hover_state.is_home())):
			return hang_state

		return hover_state

	if(is_hanging || (current_state == hover_state && hover_state.is_ready())):
		return swoop_state

	return hover_state
