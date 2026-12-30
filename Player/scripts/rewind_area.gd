class_name RewindArea extends Area2D
# The barrier around the player that rewinds things. It deals no damage, it only
# looks for Rewindable objects. The Rewind state turns it on and off.
# Its size and shape come from the CollisionShape2D child, edit them there

signal hit_rewindable


#region / export variables
@export var barrier_color : Color = Color("#D6B872")
@export var success_color : Color = Color("#7FC4A4")

# How far away an enemy or cannon can be to get locked on to
@export var lock_on_range : float = 1200.0

# The arrow that shows where the shot will go
@export var aim_color : Color = Color("#FFF3D0")
@export var aim_distance : float = 74.0
@export var aim_size : float = 13.0
#endregion


#region / standard variables
var has_hit : bool = false

# True if the rewind was started with the right mouse button. Shots then go to the
# cursor. E and controllers lock on to a target instead, see get_lock_on_target()
var aims_with_mouse : bool = false
#endregion


#region / on-ready variables
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var damage_area: DamageArea = %DamageArea
#endregion


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	set_collision_mask_value(Rewindable.REWINDABLE_LAYER, true)

	monitorable = false
	monitoring = false
	visible = false

	area_entered.connect(_on_area_entered)
	damage_area.barrier = self


# Runs before the states see the button, so this is already right when the barrier starts
func _input(event : InputEvent) -> void:
	if(event.is_action_pressed("rewind")):
		aims_with_mouse = event is InputEventMouseButton


# The arrow has to follow the cursor or the target
func _process(_delta : float) -> void:
	if(visible):
		queue_redraw()


func activate() -> void:
	has_hit = false
	visible = true

	# Deferred because the player can get hit, and leave the state, in the
	# middle of a physics step
	set_deferred("monitoring", true)

	queue_redraw()


func deactivate() -> void:
	visible = false
	set_deferred("monitoring", false)


func _on_area_entered(area : Area2D) -> void:
	if(area is not Rewindable):
		return

	# Away from the player, so things on the left get pushed left
	var side : float = -1.0 if area.global_position.x < global_position.x else 1.0

	# Read when the shot touches the barrier, not on the button press, so the
	# player can still change their mind
	var target : DamageArea = get_lock_on_target()
	var aim : Vector2 = get_aim(area.global_position, target)

	area.has_exact_aim = aims_with_mouse || target != null
	if(area.rewind(Vector2(side, 0), aim)):
		has_hit = true
		hit_rewindable.emit()
		queue_redraw()


# Where a shot at this position should go. Measured from the shot and not from the
# player, so it flies exactly through the cursor or the target.
# Zero = back the way it came, when there is no target and no direction is held
func get_aim(from : Vector2, target : DamageArea) -> Vector2:
	if(aims_with_mouse):
		return get_global_mouse_position() - from

	if(target):
		return get_middle(target) - from

	return Input.get_vector("left", "right", "up", "down")


# The enemy or cannon closest to the held direction, or the nearest one if nothing is
# held. Null while aiming with the mouse, or if there is nothing to hit
func get_lock_on_target() -> DamageArea:
	if(aims_with_mouse):
		return null

	var held : Vector2 = Input.get_vector("left", "right", "up", "down")
	var best : DamageArea = null
	var best_score : float = INF

	for target : DamageArea in get_tree().get_nodes_in_group(DamageArea.TARGET_GROUP):
		var to_target : Vector2 = get_middle(target) - global_position
		if(to_target.length() > lock_on_range || !can_reach(target)):
			continue

		# Lower is better: the distance, or how far it is from the held direction
		var score : float = to_target.length()
		if(held != Vector2.ZERO):
			score = absf(held.angle_to(to_target))

			# Never fire away from where the player is holding
			if(score > PI / 2.0):
				continue

		if(score < best_score):
			best = target
			best_score = score

	return best


# False if a wall or the ground (layer 1) is in the way, so the shot would never arrive
func can_reach(target : DamageArea) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, get_middle(target), 1)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


# The middle of its collision shape. Some have their shape far away from their own position
func get_middle(target : DamageArea) -> Vector2:
	for c in target.get_children():
		if(c is CollisionShape2D):
			return c.global_position

	return target.global_position


# Called by the player's DamageArea. A fast shot can touch the barrier and the player
# in the same frame, so this makes sure the barrier always wins
func blocks(attack_area : AttackArea) -> bool:
	var attacker : Node = attack_area.get_parent()
	if(!visible || attacker is not Rewindable):
		return false

	_on_area_entered(attacker)
	return attacker.is_rewound


# Placeholder look until there is art for the time magic. Draws the real
# collision shape, so what the player sees is exactly what gets rewound
func _draw() -> void:
	var color : Color = success_color if has_hit else barrier_color
	draw_set_transform_matrix(collision_shape.transform)
	collision_shape.shape.draw(get_canvas_item(), Color(color, 0.35))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_aim_arrow()


# A small arrow just outside of the barrier, pointing where the shot will go
func draw_aim_arrow() -> void:
	var forward : Vector2 = get_aim(global_position, get_lock_on_target()).normalized()
	var side : Vector2 = forward.orthogonal() * aim_size * 0.7
	var tip : Vector2 = forward * (aim_distance + aim_size)
	var back : Vector2 = forward * aim_distance

	# Nothing to aim at, so the shot just goes back the way it came
	if(forward == Vector2.ZERO):
		return

	draw_colored_polygon([tip, back + side, back - side], aim_color)
