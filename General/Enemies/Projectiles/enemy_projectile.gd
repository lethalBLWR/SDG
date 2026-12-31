class_name EnemyProjectile extends RewindableProjectile
# A shot with a sprite, for things that enemies throw. It can fall, spin and grow.
# Reflecting it works the same as for cannon shots


#region / export variables
@export_group("Look")
# Each shot picks one of these frames of the sprite
@export var frames : Array[int] = [0]

# 0 = doesn't spin
@export_range(-1440.0, 1440.0, 1.0, "suffix:°/s") var spin_speed : float = 360.0

# How big the sprite is at the end of its lifetime. 1 = doesn't grow
@export_range(0.1, 5.0, 0.05) var end_scale : float = 1.0

@export_group("Movement")
# 0 = flies straight
@export var fall_gravity : float = 0.0
#endregion


#region / on-ready variables
@onready var sprite : Sprite2D = $Sprite2D
#endregion


func _ready() -> void:
	super()
	sprite.frame = frames.pick_random()


func _physics_process(delta : float) -> void:
	# A reflected shot flies straight back
	if(!is_rewound):
		velocity.y += fall_gravity * delta

	super(delta)


func _process(delta : float) -> void:
	sprite.rotation_degrees += spin_speed * delta
	sprite.scale = Vector2.ONE * lerpf(end_scale, 1.0, time_left / lifetime)
