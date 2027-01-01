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
	if(area is Rewindable):
		reflect(area)


# Returns true if it worked. Shots fly back to whoever fired them, and attacks hurt the
# attacker, so there is nothing to aim. Each Rewindable decides that by itself
func reflect(rewindable : Rewindable) -> bool:
	# Away from the player, so things on the left get pushed left
	var side : float = 1.0
	if(rewindable.global_position.x < global_position.x):
		side = -1.0

	if(!rewindable.rewind(Vector2(side, 0))):
		return false

	has_hit = true
	hit_rewindable.emit()
	queue_redraw()
	return true


# Called by the player's DamageArea when something hits them. This is how attacks get
# reflected. A fast shot can also touch the barrier and the player in the same frame, so
# this makes sure the barrier always wins
func blocks(attack_area : AttackArea) -> bool:
	var rewindable : Rewindable = attack_area.rewindable
	if(!visible || !rewindable):
		return false

	return reflect(rewindable) || rewindable.is_rewound


# Placeholder look until there is art for the time magic. Draws the real
# collision shape, so what the player sees is exactly what gets rewound
func _draw() -> void:
	var color : Color = barrier_color
	if(has_hit):
		color = success_color

	draw_set_transform_matrix(collision_shape.transform)
	collision_shape.shape.draw(get_canvas_item(), Color(color, 0.35))
	draw_set_transform_matrix(Transform2D.IDENTITY)
