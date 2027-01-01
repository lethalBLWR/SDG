class_name Rewindable extends Area2D
# Anything with this can be reflected by the player's rewind. Three ways to use it:
#  1. Attacks: add it as a child of the AttackArea. Reflecting the attack stops it, and
#     the attacker takes the damage instead. It doesn't need a collision shape for this,
#     because it uses the one of the AttackArea, so ignore the editor's warning
#  2. Projectiles: extend it, and override _on_rewound() (see rewindable_projectile.gd)
#  3. Objects: add it as a child of any object, and connect its "rewound" signal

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

# The attack this was added to. Empty for projectiles and objects
var attack : AttackArea
#endregion


func _ready() -> void:
	# Set here so it can't be forgotten in the Inspector
	collision_layer = 0
	collision_mask = 0
	if(get_parent() is AttackArea):
		# Not on the layer, because the barrier should only react when the attack
		# really hits, and not to an enemy that is just standing there
		attack = get_parent()
		attack.rewindable = self
	else:
		set_collision_layer_value(REWINDABLE_LAYER, true)

	# A projectile has its AttackArea inside of it instead
	for c in get_children():
		if(c is AttackArea):
			c.rewindable = self

	update_tint()


# Called by the player's RewindArea. Returns true if it worked
func rewind(direction : Vector2) -> bool:
	if(!can_be_rewound || is_rewound):
		return false

	# Attacks come back with every swing, so they never stay rewound
	if(attack):
		hurt_attacker()
		rewound.emit(direction)
		return true

	is_rewound = true
	update_tint()

	_on_rewound(direction)
	rewound.emit(direction)

	return true


# What the rewind does to this object. Override this in classes that extend Rewindable
func _on_rewound(_direction : Vector2) -> void:
	pass


# The attacker takes the damage of its own attack
func hurt_attacker() -> void:
	var attacker : DamageArea = get_attacker()
	if(attacker):
		attack.hit(attacker)


# The DamageArea of whoever this attack belongs to. Looks further and further up from the
# attack, and stops at the root of the enemy's scene. Null if it can't be hurt
func get_attacker() -> DamageArea:
	var node : Node = attack.get_parent()

	while(node):
		for c in node.get_children():
			if(c is DamageArea):
				return c

		if(node == attack.owner):
			return null

		node = node.get_parent()

	return null


# Makes it rewindable again, like when a flower blooms a second time
func reset() -> void:
	is_rewound = false
	update_tint()


func current_color() -> Color:
	if(is_rewound):
		return rewound_color

	return rewindable_color


func update_tint() -> void:
	if(tint_target):
		tint_target.modulate = current_color()
