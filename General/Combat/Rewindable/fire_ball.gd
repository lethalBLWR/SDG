class_name FireBall extends RewindableProjectile
# A burning cannonball. It flies and reflects like a normal shot.
# How much it burns is set on its AttackArea node, under "Burn"


#region / constant variables
const BALL_COLOR : Color = Color("#5C2B1C")
#endregion


#region / on-ready variables
@onready var flame: AnimatedSprite2D = $FlamePivot/Flame
@onready var flame_pivot: Node2D = $FlamePivot
#endregion


func _ready() -> void:
	super()
	flame.frame = randi_range(0, 4)


# The flame is drawn pointing up, so turn it to trail behind the ball. Every step,
# because a reflected ball can keep turning
func _physics_process(delta : float) -> void:
	super(delta)
	flame_pivot.rotation = velocity.angle() - PI / 2.0


# The ring keeps the same colors as every other shot, so players know if it can be reflected
func _draw() -> void:
	draw_circle(Vector2.ZERO, 12.0, BALL_COLOR)
	draw_arc(Vector2.ZERO, 12.0, 0.0, TAU, 24, current_color(), 3.0, true)
