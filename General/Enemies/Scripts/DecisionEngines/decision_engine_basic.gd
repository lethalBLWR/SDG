class_name DecisionEngineBasic extends DecisionEngine

#meta-name: DecisionEngine


# Included in DecisionEngine: 
# var enemy : Enemy 
# var current_state : EnemyState
# var blackboard : Blackboard
@onready var es_walk: ESWalk = %ESWalk
@onready var es_stun: ESStun = %ESStun
@onready var es_death: ESDeath = %ESDeath

# Empty if the enemy doesn't have one, and then it only walks
@onready var es_chase: ESChase = get_node_or_null("%ESChase")



func _ready() -> void:
	await super()
	
	
func decide() -> EnemyState:
	# Example decisions
	if blackboard.damage_source:
		if blackboard.health <= 0:
			return es_death
		else:
			return es_stun
	
	if current_state is ESDeath or not blackboard.can_decide:
		return null
	
	# Sees the player, or goes to look at a sound
	if(es_chase && (blackboard.target || blackboard.is_searching)):
		return es_chase

	if(blackboard.edge_detected):
		enemy.change_dir(-blackboard.dir)
	return es_walk # default state
