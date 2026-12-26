class_name RewindArea extends Area2D
# The barrier around the player that rewinds things. It deals no damage, it only
# looks for Rewindable objects. The Rewind state turns it on and off.
# Its size and shape come from the CollisionShape2D child, edit them there

signal hit_rewindable


#region / export variables
@export var barrier_color : Color = Color("#D6B872")
@export var success_color : Color = Color("#7FC4A4")
#endregion


#region / standard variables
var has_hit : bool = false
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
	# player can still change their mind. Zero if no direction is held
	var aim : Vector2 = Input.get_vector("left", "right", "up", "down")

	if(area.rewind(Vector2(side, 0), aim)):
		has_hit = true
		hit_rewindable.emit()
		queue_redraw()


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
