@tool
@icon("res://Assets/icons/moving_platform.svg")
class_name MovingPlatform extends Node2D
# A platform that travels to the end of its blue range box and back.
# Only the "Platform" node moves. This root node marks the original position

enum Direction { RIGHT, LEFT, UP, DOWN }
enum Mode {
	ALWAYS,  # moves back and forth all the time
	SWITCH,  # waits for a Switch child, or for activate()
	PLAYER,  # moves while the player stands on it, goes back when they leave
}


#region / constant variables
const DIRECTION_VECTORS : Dictionary = {
	Direction.RIGHT: Vector2.RIGHT,
	Direction.LEFT: Vector2.LEFT,
	Direction.UP: Vector2.UP,
	Direction.DOWN: Vector2.DOWN,
}
#endregion


#region / export variables
@export var mode : Mode = Mode.ALWAYS :
	set(value):
		mode = value
		update_configuration_warnings()

# Switch and Player modes only. On = back and forth, off = stop at the end
@export var loop : bool = true

@export_group("Range")
@export var direction : Direction = Direction.RIGHT :
	set(value):
		direction = value
		_update_range()

@export_range(10, 2000, 1, "or_greater", "suffix:px") var travel_distance : float = 300.0 :
	set(value):
		travel_distance = value
		_update_range()

@export_group("Movement")
@export_range(10, 1000, 1, "or_greater", "suffix:px/s") var speed : float = 125.0

# Pause at each end
@export_range(0.0, 10.0, 0.1, "suffix:s") var wait_time : float = 0.5

# Player mode only: how long after the player leaves before it goes back
@export_range(0.0, 10.0, 0.1, "suffix:s") var return_delay : float = 1.0
#endregion


#region / standard variables
# How far along the range it is: 0 = original position, travel_distance = the end
var progress : float = 0.0
var target : float = 0.0
var wait_timer : float = 0.0
var return_timer : float = 0.0
var is_active : bool = false
var rider : Player = null
#endregion


#region / on-ready variables
@onready var platform: AnimatableBody2D = $Platform
@onready var platform_shape: CollisionShape2D = $Platform/CollisionShape2D
@onready var rider_area: Area2D = $Platform/RiderArea
@onready var range_shape: CollisionShape2D = $RangeArea/CollisionShape2D
#endregion


func _ready() -> void:
	# Every platform needs its own box, because a copy would share the same size
	range_shape.shape = RectangleShape2D.new()
	_update_range()

	if(Engine.is_editor_hint()):
		set_physics_process(false)
		child_entered_tree.connect(_on_children_changed)
		child_exiting_tree.connect(_on_children_changed)
		return

	rider_area.body_entered.connect(_on_rider_entered)
	rider_area.body_exited.connect(_on_rider_exited)

	if(mode == Mode.ALWAYS):
		activate()
	elif(mode == Mode.SWITCH):
		for c in get_children():
			if(c is Switch):
				c.activated.connect(activate)

				if(c.is_open):
					activate()


func _physics_process(delta : float) -> void:
	if(mode == Mode.PLAYER):
		_check_rider(delta)

	if(wait_timer > 0):
		wait_timer -= delta
		return

	if(progress == target):
		return

	progress = move_toward(progress, target, speed * delta)
	platform.position = DIRECTION_VECTORS[direction] * progress

	if(progress == target):
		_on_end_reached()


# Starts moving. Can also be called from a level script or connected to a signal
func activate() -> void:
	if(is_active):
		return

	is_active = true
	wait_timer = 0
	target = travel_distance


# Goes back to the original position and stays there
func return_to_start() -> void:
	is_active = false
	wait_timer = 0
	target = 0.0


func _on_end_reached() -> void:
	if(!is_active):
		return

	if(loop || mode == Mode.ALWAYS):
		wait_timer = wait_time

		# Turn around
		if(progress > 0):
			target = 0.0
		else:
			target = travel_distance


func _check_rider(delta : float) -> void:
	# is_on_floor() ignores a player who is only jumping past
	if(rider != null && rider.is_on_floor()):
		return_timer = return_delay
		activate()
	elif(is_active):
		return_timer -= delta
		if(return_timer <= 0):
			return_to_start()


func _on_rider_entered(body : Node2D) -> void:
	if(body is Player):
		rider = body


func _on_rider_exited(body : Node2D) -> void:
	if(body == rider):
		rider = null


# Stretches the box from the platform's starting spot to where it will stop
func _update_range() -> void:
	# Setters can run while the scene is still loading, before the child nodes exist
	if(!is_node_ready()):
		return

	var travel : Vector2 = DIRECTION_VECTORS[direction] * travel_distance
	var platform_size : Vector2 = (platform_shape.shape as RectangleShape2D).size
	(range_shape.shape as RectangleShape2D).size = platform_size + travel.abs()
	range_shape.position = platform_shape.position + travel / 2.0


func _on_children_changed(_node : Node) -> void:
	# Deferred, because child_exiting_tree fires before the child is gone
	update_configuration_warnings.call_deferred()


func _get_configuration_warnings() -> PackedStringArray:
	if(mode != Mode.SWITCH):
		return []

	for c in get_children():
		if(c is Switch):
			return []

	return ["Switch mode needs a Switch node as a child, or something that calls activate()"]
