@tool
@icon("res://Assets/icons/enemy.svg")
class_name Enemy extends CharacterBody2D

signal direction_changed( new_dir )
signal was_hit( a : AttackArea )
signal was_killed()

@export var health : float = 3
@export var affected_by_gravity : bool = true
@export var face_left_on_start : bool = false :
	set(value):
		face_left_on_start = value
		_update_face_left()

var sprite : Sprite2D
var animation : AnimationPlayer
var damage_area : DamageArea
var hazard_area : HazardArea
var edge_detector : EdgeDetector

var state_machine : EnemyStateMachine
var decision_engine : DecisionEngine
var blackboard : Blackboard


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if(Engine.is_editor_hint()):
		set_physics_process(false)
		# The setter runs before the sprite exists when a scene opens, so do it again here
		_update_face_left()

		# Re-check the yellow warnings when nodes are added or removed
		child_order_changed.connect(update_configuration_warnings)
		return
	setup()


func setup() -> void:
	blackboard = Blackboard.new()
	blackboard.health = health

	for c in get_children():
		if(c is AnimationPlayer):
			animation = c
		elif(c is Sprite2D):
			sprite = c
		elif(c is DamageArea && !damage_area):
			damage_area = c
			c.damage_taken.connect(_on_damage_taken)
		elif(c is HazardArea && !hazard_area):
			hazard_area = c
		elif(c is EdgeDetector && !edge_detector):
			edge_detector = c
			direction_changed.connect(c.direction_changed)
		elif(c is EnemyStateMachine && !state_machine):
			state_machine = c
		elif(c is DecisionEngine && !decision_engine):
			decision_engine = c
		elif(c is DecisionEngine):
			push_warning("%s has two decision engines, so %s is ignored" % [name, c.name])
	if(state_machine && decision_engine):
		state_machine.setup(self, blackboard)
		decision_engine.enemy = self
		decision_engine.blackboard = blackboard
	else:
		set_physics_process(false)


func _physics_process(delta: float) -> void:
	blackboard.update_distance_to_target(global_position)
	state_machine.change_state(decision_engine.decide())

	if(affected_by_gravity):
		velocity += get_gravity() * delta

	state_machine.physics_update(delta)
	move_and_slide()


func change_dir(new_dir : float) -> void:
	blackboard.dir = new_dir
	direction_changed.emit( new_dir )
	if (sprite):
		if(new_dir < 0):
			sprite.flip_h = true
		elif(new_dir > 0):
			sprite.flip_h = false


# True if the enemy is walking into a wall, or there is no ground in front of them
func should_turn_around() -> bool:
	# The normal points away from the wall. Opposite signs = walking towards it
	if(is_on_wall() && get_wall_normal().x * blackboard.dir < 0):
		return true

	return edge_detector != null && is_on_floor() && edge_detector.is_at_edge()


func play_animation(anim_name : String) -> void:

	if(animation.has_animation(anim_name)):
		animation.play(anim_name)
	else:
		printerr("No animation found ", anim_name)


func _on_damage_taken(a : AttackArea) -> void:
	# Already dead, so a second hit in the same frame can't kill it twice
	if(blackboard.health <= 0):
		return

	blackboard.damage_source = a

	# get_damage() adds the extra damage from paralysis
	blackboard.health -= damage_area.get_damage(a)
	if(blackboard.health <= 0):
		damage_area.queue_free()
		hazard_area.queue_free()
		was_killed.emit()

	was_hit.emit(a)


# Fell into a pit. Counts as defeated, and still drops its coins
func burn_up() -> void:
	blackboard.health = 0
	VisualEffects.hit_dust(global_position)
	was_killed.emit()
	queue_free()


## configuration warnings for all critical nodes
func _get_configuration_warnings() -> PackedStringArray:
	var warnings : PackedStringArray = []

	if(!find_children( "*", "AnimationPlayer", false)):
		warnings.append( "Requires an AnimationPlayer!" )

	if(!find_children( "*", "Sprite2D", false )):
		warnings.append( "Requires a Sprite2D!" )

	if(!find_children( "*", "DamageArea", false)):
		warnings.append( "Requires a DamageArea node!" )
	if (!find_children( "*", "HazardArea", false )):
		warnings.append( "Requires a HazardArea node!" )
	if (!find_children( "*", "EnemyStateMachine", false )):
		warnings.append( "Requires an EnemyStateMachine node!" )
	if (!find_children( "*", "DecisionEngine", false )):
		warnings.append( "Requires a DecisionEngine node!" )
	if(find_children( "*", "DecisionEngine", false ).size() > 1):
		warnings.append( "Has more than one DecisionEngine. Only the top one is used!" )

	return warnings


func _update_face_left() -> void:
	if(!Engine.is_editor_hint()):
		return
	for c in get_children():
		if(c is Sprite2D):
			c.flip_h = face_left_on_start
