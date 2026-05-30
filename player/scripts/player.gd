class_name Player extends CharacterBody2D


#region / on-ready variables

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_stand: CollisionShape2D = $CollisionStand
@onready var collision_crouch: CollisionShape2D = %CollisionCrouch
@onready var one_way_platform_ray_cast: RayCast2D = %OneWayPlatformRayCast

#endregion


#region / export variables
@export var move_speed : float = 800
@export var jump_velocity : float = 550
#endregion

#region / state machine variables
var states : Array[PlayerState]
var current_state : PlayerState :
	get : return states.front()
var previous_state : PlayerState :
	get : return states[ 1 ]
#endregion

#region / standard variables
var direction : Vector2 = Vector2.ZERO
# This is a constant that describes the gravity that acts on the player
var gravity : float = 1800
var gravity_multiplier : float = 1.0
#endregion

func _ready() -> void:
	initialize_states()
	pass

func _unhandled_input(event: InputEvent) -> void:
	change_state( current_state.handle_input( event ))
	pass

func _process(_delta: float) -> void:
	update_direction()
	change_state( current_state.process( _delta ))
	pass

func _physics_process(_delta: float) -> void:
	velocity.y += gravity * _delta * gravity_multiplier
	move_and_slide()
	change_state( current_state.physics_process( _delta ))
	pass

func initialize_states() -> void:
	states = []
	#gather all states
	for c in $States.get_children():
		if c is PlayerState:
			states.append( c )
			c.player = self
		pass
	
	if states.size() == 0:
		return
	
	#initialize all states
	for state in states:
		state.init()
		
	#set our first state
	change_state( current_state )
	current_state.enter()
	$Label.text = current_state.name
	pass
	
	
func change_state( new_state : PlayerState) -> void:
	if new_state == null:
		return
	elif new_state == current_state:
		return
		
	if current_state:
		current_state.exit()
		
	states.push_front( new_state )
	current_state.enter()
	states.resize( 3 )
	$Label.text = current_state.name
	pass
	
func update_direction() -> void:
	#var prev_direction : Vector2 = direction
	
	
	var x_axis = Input.get_axis("left", "right")
	var y_axis = Input.get_axis("up", "down")
	direction = Vector2(x_axis, y_axis)
	pass
