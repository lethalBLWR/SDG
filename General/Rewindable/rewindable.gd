class_name Rewindable extends Area2D
# Anything with this can be hit by the player's rewind. Two ways to use it:
#  1. Add it as a child of any object, and connect its "rewound" signal
#  2. Extend it, and override _on_rewound() (see rewindable_projectile.gd)

# direction = away from the player, left or right
signal rewound(direction : Vector2)


#region / constant variables
# Physics layer 10. Only the player's RewindArea looks at this layer
const REWINDABLE_LAYER : int = 10
#endregion


#region / export variables
# Turn off while the object shouldn't react, like before a flower blooms
@export var can_be_rewound : bool = true

# The sprite (or parent of several sprites) that shows the colors below. Optional
@export var tint_target : CanvasItem

# Tells the player "this can be rewound"
@export var rewindable_color : Color = Color("#E0807A")

# Tells the player "the rewind worked"
@export var rewound_color : Color = Color("#7FC4A4")
#endregion


#region / standard variables
# True after a rewind, until reset() is called. Stops it from being rewound twice
var is_rewound : bool = false

# Set by RewindArea when the player aims with the mouse, which is precise enough to
# not need any help (see return_assist in rewindable_projectile.gd)
var has_exact_aim : bool = false
#endregion


func _ready() -> void:
	# Set here so it can't be forgotten in the Inspector
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(REWINDABLE_LAYER, true)
	update_tint()


# Called by the player's RewindArea. Returns true if it worked
# aim = the direction the player is holding, or zero if they aren't holding one
func rewind(direction : Vector2, aim : Vector2 = Vector2.ZERO) -> bool:
	if(!can_be_rewound || is_rewound):
		return false

	is_rewound = true
	update_tint()

	_on_rewound(direction, aim)
	rewound.emit(direction)

	return true


# What the rewind does to this object. Override this in classes that extend Rewindable
func _on_rewound(_direction : Vector2, _aim : Vector2) -> void:
	pass


# Makes it rewindable again, like when a flower blooms a second time
func reset() -> void:
	is_rewound = false
	update_tint()


func current_color() -> Color:
	return rewound_color if is_rewound else rewindable_color


func update_tint() -> void:
	if(tint_target):
		tint_target.modulate = current_color()
