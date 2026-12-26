class_name RewindableProjectile extends Rewindable
# Flies in a straight line and hurts the player. A rewind sends it where the player
# aims, or back the way it came, and from then on it hurts enemies instead


#region / export variables
@export var speed : float = 350.0

# Removed after this long, so missed shots don't fly forever
@export_range(0.5, 20.0, 0.5, "suffix:s") var lifetime : float = 6.0

@export_group("After Rewind")
@export var rewound_damage : float = 1.0

# 1 = same speed as before, 2 = twice as fast
@export var rewound_speed_multiplier : float = 1.0

# Aiming this close to the way it came sends it exactly back, so running towards a
# cannon still hits it. Keep it under 22.5, or it covers the diagonals too
@export_range(0.0, 22.0, 0.5, "suffix:°") var return_assist : float = 20.0

# What it can hurt after being sent back. Layer 6 is Enemy
@export_flags_2d_physics var rewound_targets : int = 32
#endregion


#region / standard variables
var velocity : Vector2 = Vector2.ZERO
var time_left : float = 0.0
#endregion


#region / on-ready variables
@onready var attack_area: AttackArea = $AttackArea
#endregion


func _ready() -> void:
	super()

	# Hit the ground and walls (layer 1)
	set_collision_mask_value(1, true)
	time_left = lifetime
	body_entered.connect(_on_wall_hit)

	# AttackArea deals the damage by itself, this only removes the projectile after
	attack_area.area_entered.connect(_on_attack_area_entered)

	# AttackArea starts turned off, because swords only hit during a swing
	attack_area.set_active(true)


# Called by whatever fires it
func launch(direction : Vector2) -> void:
	velocity = direction.normalized() * speed


func _physics_process(delta: float) -> void:
	position += velocity * delta

	time_left -= delta
	if(time_left <= 0):
		queue_free()


func _on_rewound(_direction : Vector2, aim : Vector2) -> void:
	velocity = get_rewound_direction(aim) * velocity.length() * rewound_speed_multiplier
	time_left = lifetime

	attack_area.damage = rewound_damage
	attack_area.collision_mask = rewound_targets
	queue_redraw()


func get_rewound_direction(aim : Vector2) -> Vector2:
	var way_back : Vector2 = -velocity.normalized()

	if(aim == Vector2.ZERO || absf(aim.angle_to(way_back)) <= deg_to_rad(return_assist)):
		return way_back

	return aim.normalized()


func _on_attack_area_entered(area : Area2D) -> void:
	# Just reflected off the player, so it isn't after them anymore
	if(is_rewound && !(area.collision_layer & rewound_targets)):
		return

	if(area is DamageArea):
		queue_free()


func _on_wall_hit(_body : Node2D) -> void:
	queue_free()


# Placeholder look until there is a sprite set as the Tint Target
func _draw() -> void:
	if(tint_target):
		return
	draw_circle(Vector2.ZERO, 12.0, Color(current_color(), 0.35))
	draw_arc(Vector2.ZERO, 12.0, 0.0, TAU, 24, current_color(), 3.0, true)
