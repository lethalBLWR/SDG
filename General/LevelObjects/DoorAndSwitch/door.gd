@tool
@icon("res://Assets/icons/door.svg")

class_name Door extends Node2D


#region / constant variables
const DOOR_CRASH_AUDIO = preload("uid://ck8vs7npe77s6")

# Measurements taken from the original door.tscn
const BOTTOM_Y : float = 9.0           # bottom of the door art, relative to the origin
const DOOR_WIDTH : float = 32.0
const OPEN_HEIGHT : float = 21.0       # how much of the door still shows when open
const TOP_MARGIN : float = 12.0        # gap between top of art and top of collision
const BOTTOM_MARGIN : float = 1.0
const COLLISION_WIDTH : float = 20.0
const MIN_COLLISION_HEIGHT : float = 6.0
#endregion



#region / export variables
@export_range(40, 20000, 1, "or_greater", "suffix:px") var height : float = 114.0 :
	set(value):
		height = value
		_update_size()

# Off = door: starts solid, then retracts when the switch is hit
# On = bridge: starts empty, then extends when the switch is hit
@export var is_bridge : bool = false :
	set(value):
		is_bridge = value
		_update_size()

# 0 = before the switch is hit, 1 = after. The AnimationPlayer animates this.
@export_range(0.0, 1.0, 0.01) var open_amount : float = 0.0 :
	set(value):
		open_amount = value
		_update_size()
#endregion


#region / on-ready variables
@onready var nine_patch_rect: NinePatchRect = %NinePatchRect
@onready var collision_shape_2d: CollisionShape2D = %CollisionShape2D
@onready var animation_player: AnimationPlayer = %AnimationPlayer
#endregion


func _ready() -> void:
	_update_size()
	if(Engine.is_editor_hint()):
		# Re-check the "Requires a Switch node" warning when children change
		child_entered_tree.connect(_on_children_changed)
		child_exiting_tree.connect(_on_children_changed)
		return

	for c in get_children():
		if(c is Switch):
			c.activated.connect(open)
			if(c.is_open):
				_on_switch_is_open()


# Turns open_amount (0 to 1) into how tall the door currently is
func _update_size() -> void:
	if(!is_bridge):
		_apply_size(lerpf(height, OPEN_HEIGHT, open_amount))
		_set_collision_disabled(false)
		return

	# In the editor a bridge always shows at full length, so it can be
	# lined up with the level
	if(Engine.is_editor_hint()):
		_apply_size(height)
		return

	# A bridge is a door in reverse: it grows from OPEN_HEIGHT to full height
	_apply_size(lerpf(OPEN_HEIGHT, height, open_amount))
	_set_collision_disabled(open_amount <= 0.0)


# Deferred, because the physics engine doesn't allow turning a shape on or
# off in the middle of a collision callback (like a shot hitting the switch)
func _set_collision_disabled(value : bool) -> void:
	if(!is_node_ready()):
		return

	collision_shape_2d.set_deferred("disabled", value)


# Sizes the art and the collision for a given visible height
func _apply_size(visible_height : float) -> void:
	# Setters can run while the scene is still loading, before the
	# child nodes exist
	if(!is_node_ready()):
		return

	# The top is based on the full height and never moves, so the door
	# shrinks upward when it opens
	var top : float = BOTTOM_Y - height
	nine_patch_rect.position = Vector2(-DOOR_WIDTH / 2.0, top)
	nine_patch_rect.size = Vector2(DOOR_WIDTH, visible_height)

	var shape := collision_shape_2d.shape as RectangleShape2D
	var collision_height : float = maxf(visible_height - TOP_MARGIN - BOTTOM_MARGIN, MIN_COLLISION_HEIGHT)
	shape.size = Vector2(COLLISION_WIDTH, collision_height)
	collision_shape_2d.position = Vector2(0, top + TOP_MARGIN + collision_height / 2.0)


# Called by the Switch child, or by an EnemyRush or EnemyGroup once the room is beaten
func open(speed : float = 1.0) -> void:
	Audio.play_spatial_sound(DOOR_CRASH_AUDIO, global_position)
	animation_player.play("open", -1, speed)


# The same animation in reverse
func close() -> void:
	Audio.play_spatial_sound(DOOR_CRASH_AUDIO, global_position)
	animation_player.play_backwards("open")


# Without the animation or the sound, for rooms that were beaten on an earlier visit
func open_at_once() -> void:
	animation_player.play("opened")


func _on_switch_is_open() -> void:
	# Already opened earlier (saved), so jump straight to the end
	open_at_once()


func _on_children_changed(_node : Node) -> void:
	# Deferred, because child_exiting_tree fires before the child is gone
	update_configuration_warnings.call_deferred()


func _get_configuration_warnings() -> PackedStringArray:
	# Don't warn while editing door.tscn itself
	if(get_tree().edited_scene_root == self):
		return []

	# These open their doors by themselves
	if(get_parent() is EnemyRush || get_parent() is EnemyGroup):
		return []

	if(_check_for_switch() == false):
		return ["Requires a Switch node"]

	return []


func _check_for_switch() -> bool:
	for c in get_children():
		if(c is Switch):
			return true
	return false
