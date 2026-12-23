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
#endregion


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	set_collision_mask_value(Rewindable.REWINDABLE_LAYER, true)

	monitorable = false
	monitoring = false
	visible = false

	area_entered.connect(_on_area_entered)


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

	if(area.rewind(Vector2(side, 0))):
		has_hit = true
		hit_rewindable.emit()
		queue_redraw()


# Placeholder look until there is art for the time magic. Draws the real
# collision shape, so what the player sees is exactly what gets rewound
func _draw() -> void:
	var color : Color = success_color if has_hit else barrier_color
	draw_set_transform_matrix(collision_shape.transform)
	collision_shape.shape.draw(get_canvas_item(), Color(color, 0.35))
