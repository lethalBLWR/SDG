class_name RespawnTracker extends Node
# Remembers the last safe ground the player stood on, and puts them back there
# when an OutOfBounds area calls respawn()


#region / constant variables
# Both feet need ground under them this far from the player's middle
const FOOT_OFFSET : float = 21.0
const BODY_HEIGHT : float = 118.0
#endregion


#region / export variables
# How far a safe spot has to be from fire, spikes and out of bounds areas
@export_range(0, 300, 1, "suffix:px") var hazard_distance : float = 48.0
@export_range(0.05, 2.0, 0.05, "suffix:s") var fade_time : float = 0.2

# Nothing can hurt the player for this long after they come back
@export_range(0.05, 5.0, 0.05, "suffix:s") var invulnerable_duration : float = 1.0
#endregion


#region / standard variables
var safe_position : Vector2 = Vector2.ZERO
var is_respawning : bool = false
var _fade : ColorRect

# Made once and reused, because the check runs every physics frame
var _hazard_query : PhysicsShapeQueryParameters2D
#endregion


#region / on-ready variables
@onready var player: Player = owner
@onready var hurt_audio: AudioStreamPlayer2D = %HurtAudio
#endregion


func _ready() -> void:
	safe_position = player.global_position

	# The fade has to keep moving while the game is paused
	process_mode = Node.PROCESS_MODE_ALWAYS
	hurt_audio.process_mode = Node.PROCESS_MODE_ALWAYS

	_create_fade()
	_create_hazard_query()

	# The old spot belongs to the old level, so start over in the new one
	SceneManager.load_scene_finished.connect(_on_load_scene_finished)


func _physics_process(_delta : float) -> void:
	if(!get_tree().paused && _is_safe()):
		safe_position = player.global_position


func respawn(damage : float = 0.0) -> void:
	if(is_respawning || SceneManager.is_transitioning || player.hp <= 0):
		return

	if(damage > 0):
		player.hp -= damage
		player.damage_taken.emit()

		hurt_audio.play()

		# Out of hp: check_death() in player.gd takes over from here
		if(player.hp <= 0):
			return

	is_respawning = true
	get_tree().paused = true

	await _fade_to(1.0)

	# A level change started at the same moment, so let that one finish instead
	if(!SceneManager.is_transitioning):
		_move_to_safe_position()

	await _fade_to(0.0)
	if(!SceneManager.is_transitioning):
		get_tree().paused = false

	is_respawning = false


func _move_to_safe_position() -> void:
	player.global_position = safe_position
	player.velocity = Vector2.ZERO
	player.attack_area.set_active(false)

	# In case they were still dropping through a one way platform
	player.drop_timer.stop()
	player.set_collision_mask_value(2, true)

	player.change_state(%Idle)
	player.damage_area.make_invulnerable(invulnerable_duration)


# Safe = standing with both feet on ground that won't move or disappear, with
# nothing dangerous nearby
func _is_safe() -> bool:
	if(!player.is_on_floor() || player.hp <= 0):
		return false

	if(player.current_state is PlayerStateTakeDamage):
		return false

	return _has_solid_ground(-FOOT_OFFSET) && _has_solid_ground(FOOT_OFFSET) && !_is_near_hazard()


func _has_solid_ground(x_offset : float) -> bool:
	var from : Vector2 = player.global_position + Vector2(x_offset, -20)

	# Mask 3 = Ground (1) and One Way Platform (2)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 40), 3)
	var hit : Dictionary = player.get_world_2d().direct_space_state.intersect_ray(query)

	if(hit.is_empty()):
		return false

	# Moving platforms can leave, and breakables can be destroyed
	if(hit.collider is AnimatableBody2D || hit.collider.get_parent() is Breakable):
		return false

	# Never respawn on top of spikes
	if(hit.collider is Spikes || hit.collider.get_parent() is Spikes):
		return false

	return true


# The box around the player that has to be free of hazards
func _create_hazard_query() -> void:
	var rect : RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2((FOOT_OFFSET + hazard_distance) * 2, BODY_HEIGHT)

	_hazard_query = PhysicsShapeQueryParameters2D.new()
	_hazard_query.shape = rect

	# Layer 9 (Hazard), used by OutOfBounds and HazardArea
	_hazard_query.collision_mask = 256
	_hazard_query.collide_with_areas = true
	_hazard_query.collide_with_bodies = false


func _is_near_hazard() -> bool:
	_hazard_query.transform = Transform2D(0, player.global_position + Vector2(0, -BODY_HEIGHT / 2))
	return !player.get_world_2d().direct_space_state.intersect_shape(_hazard_query, 1).is_empty()


func _on_load_scene_finished() -> void:
	safe_position = player.global_position


# A black screen on top of everything, see-through until it's needed
func _create_fade() -> void:
	var layer : CanvasLayer = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)

	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE

	layer.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _fade_to(alpha : float) -> void:
	var tween : Tween = create_tween()
	tween.tween_property(_fade, "modulate:a", alpha, fade_time)
	await tween.finished
