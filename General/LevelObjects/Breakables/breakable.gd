@tool
@icon("res://Assets/icons/breakable.svg")

class_name Breakable extends Node2D

signal destroyed
signal damage_taken

#region / export variables
@export_range(1, 20, 1, "or_greater") var hits_to_break : int = 3

# Turn off when the parent saves its own state, like AbilityPickup does
@export var save_when_broken : bool = true

# Any image, or an AtlasTexture to use one piece of a tileset
@export var texture : Texture2D :
	set(value):
		# Follow edits made inside the texture (like an AtlasTexture's region)
		if(texture && texture.changed.is_connected(_update_look)):
			texture.changed.disconnect(_update_look)
		texture = value
		if(texture):
			texture.changed.connect(_update_look)
		_update_look()

# Makes it wider (x) or taller (y) by repeating the texture.
# Decimals work too: 2.5 is two whole tiles and half of another
@export var tile_count : Vector2 = Vector2.ONE :
	set(value):
		tile_count = value.max(Vector2(0.1, 0.1))
		_update_look()

@export_category("Particles")
@export var emission_offset : Vector2 = Vector2.ZERO

# Every entry in the list makes its own burst
@export var hit_particles : Array[HitParticleSettings]
@export var destroy_particles : Array[HitParticleSettings]

@export_category("Audio")
@export var hit_audio : AudioStream = preload("uid://cyeo6ro2lhcw6")
@export var destroy_audio : AudioStream = preload("uid://dbhv7l6m7eo2n")
#endregion


#region / standard variables
# The art size the automatic collision shapes were last fitted to
var _fitted_size : Vector2 = Vector2.ZERO
#endregion


func _ready() -> void:
	if(texture):
		_fitted_size = _get_art_size()

	_update_look()
	if(Engine.is_editor_hint()):
		# Re-check the yellow warning when children are added or removed
		child_order_changed.connect(update_configuration_warnings)
		update_configuration_warnings()
		return

	# Broken earlier, so don't bring it back
	if(save_when_broken && SaveManager.persistent_data.get(unique_name(), "") == "broken"):
		queue_free()
		return

	for c in get_children():
		if(c is DamageArea):
			c.damage_taken.connect(_on_damage_taken)

	pass


# Every hit counts as one, no matter how much damage the weapon does
func _on_damage_taken(attack_area : AttackArea) -> void:
	# Already broken and fading out, so ignore extra hits
	if(hits_to_break <= 0):
		return

	hits_to_break -= 1

	var pos : Vector2 = global_position + emission_offset

	# Pieces fly away from whoever is attacking
	var dir : Vector2 = Vector2.RIGHT
	if(attack_area.global_position.x > global_position.x):
		dir = Vector2.LEFT

	if(hits_to_break > 0):
		damage_taken.emit()
		Audio.play_spatial_sound(hit_audio, pos)
		_spawn_particles(hit_particles, pos, dir)
	else:
		Audio.play_spatial_sound(destroy_audio, pos)
		_spawn_particles(destroy_particles, pos, dir)

		clear_collision()

		# Kept in the save file the next time the player uses a save point
		if(save_when_broken):
			SaveManager.persistent_data[unique_name()] = "broken"

		destroyed.emit()

		var tween : Tween = create_tween()
		tween.tween_property(self, "modulate", Color(modulate, 0), 0.4)
		await tween.finished
		queue_free()


# Builds an ID like "uid://abc123/Walls/Breakable" from the level and where
# this node sits in it, so the save file can tell breakables apart.
# Renaming or re-parenting a breakable gives it a new ID
func unique_name() -> String:
	# Made by code instead of placed in a level
	if(owner == null):
		return str(get_path())
	return ResourceUID.path_to_uid(owner.scene_file_path) + "/" + str(owner.get_path_to(self))


func _spawn_particles(list : Array[HitParticleSettings], pos : Vector2, dir : Vector2) -> void:
	for settings in list:
		VisualEffects.hit_particles(pos, dir, settings)


# Width and height of the whole thing, rounded to whole pixels
func _get_art_size() -> Vector2:
	return (texture.get_size() * tile_count).round().max(Vector2.ONE)


# Draws the repeats from the bottom left. The node's origin is the bottom
# middle, and a partial tile gets cut off at the right or the top
func _draw() -> void:
	if(texture == null):
		return

	var tile_size : Vector2 = texture.get_size()
	var art_size : Vector2 = _get_art_size()

	for x in ceili(art_size.x / tile_size.x):
		for y in ceili(art_size.y / tile_size.y):
			var offset : Vector2 = tile_size * Vector2(x, y)

			# How much of this tile fits, a whole tile or what's left
			var piece : Vector2 = tile_size.min(art_size - offset)
			var pos : Vector2 = Vector2(offset.x - art_size.x / 2, -offset.y - piece.y)
			var source : Rect2 = Rect2(Vector2(0, tile_size.y - piece.y), piece)
			draw_texture_rect_region(texture, Rect2(pos, piece), source)


# Redraws the art and makes sure the child nodes and shapes are set up
func _update_look() -> void:
	# The setters can run before the child nodes exist
	if(!is_node_ready()):
		return

	queue_redraw()
	update_configuration_warnings()
	if(texture == null):
		return

	_add_missing_nodes()
	for c in get_children():
		if(c is DamageArea):
			# Always layer 7 (Breakable), which is what the sword looks for
			c.collision_layer = 64
			c.collision_mask = 0

		if(c is StaticBody2D || c is DamageArea):
			_fit_shapes(c)

	_fitted_size = _get_art_size()


# Gives the node a shape that fits the texture if it has none. The shape
# follows the art until it's edited by hand, then it's left alone
func _fit_shapes(node : CollisionObject2D) -> void:
	var has_shape : bool = false

	for c in node.get_children():
		if(c is CollisionPolygon2D):
			has_shape = true
		elif(c is CollisionShape2D):
			has_shape = true
			if(c.shape == null || _is_automatic(c)):
				_fit(c)

	if(!has_shape):
		var shape_node : CollisionShape2D = CollisionShape2D.new()
		_add_node(shape_node, "CollisionShape2D", node)
		_fit(shape_node)


# True if the shape is still exactly how _fit() left it
func _is_automatic(shape_node : CollisionShape2D) -> bool:
	if(shape_node.shape is not RectangleShape2D):
		return false
	return (shape_node.shape.size.is_equal_approx(_fitted_size)
		&& shape_node.transform.is_equal_approx(_fit_transform(shape_node, _fitted_size)))


func _fit(shape_node : CollisionShape2D) -> void:
	var size : Vector2 = _get_art_size()

	if(shape_node.shape == null || size != _fitted_size):
		# A new shape each time, so two breakables never share one
		var rect : RectangleShape2D = RectangleShape2D.new()
		rect.size = size
		shape_node.shape = rect
		shape_node.transform = _fit_transform(shape_node, size)


# Centered on the art, even if the parent node has been moved
func _fit_transform(shape_node : CollisionShape2D, size : Vector2) -> Transform2D:
	var center : Transform2D = Transform2D(0, Vector2(0, -size.y / 2))
	return shape_node.get_parent().transform.affine_inverse() * center


# Adds the two nodes a Breakable needs: one to block the player, one for
# the sword to hit
func _add_missing_nodes() -> void:
	var has_body : bool = false

	for c in get_children():
		if(c is StaticBody2D):
			has_body = true

	if(!has_body):
		var body : StaticBody2D = StaticBody2D.new()
		body.collision_layer = 1   # Ground
		body.collision_mask = 0
		_add_node(body, "StaticBody2D", self)

	if(!_check_for_damage_area()):
		_add_node(DamageArea.new(), "DamageArea", self)


func _add_node(node : Node, node_name : String, parent : Node) -> void:
	node.name = node_name
	parent.add_child(node)

	# Setting the owner makes it show in the Scene dock, so it can be
	# edited there and gets saved with the scene
	if(owner):
		node.owner = owner
	else:
		node.owner = self


func _get_configuration_warnings() -> PackedStringArray:
	if(texture == null):
		return ["Needs a Texture"]
	elif(_check_for_damage_area() == false):
		return ["Requires a DamageArea node"]
	else:
		return []


func clear_collision() -> void:
	for c in get_children():
		if(c is StaticBody2D):
			c.queue_free()

	pass


func _check_for_damage_area() -> bool:
	for c in get_children():
		if(c is DamageArea):
			return true
	return false
