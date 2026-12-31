@tool
@icon("res://Assets/icons/cannon.svg")
class_name Cannon extends Node2D
# Shoots projectiles that the player can rewind back at it.
# @tool runs this in the editor too, only so the barrel shows where it's aiming
# and the purple circle shows how far it can see the player

# Sent as soon as the health runs out, before the fade
signal destroyed


#region / constant variables
# How far the barrel kicks back after a shot, in pixels
const RECOIL : float = 10.0

# The player's position is at their feet, so aim this much higher
const PLAYER_CENTER : Vector2 = Vector2(0, -59)

# Dark purple, for the circle that shows Fire Range
const RANGE_COLOR : Color = Color("#5A189A")
const RANGE_FILL_ALPHA : float = 0.2
const RANGE_LINE_WIDTH : float = 6.0
#endregion


#region / export variables
@export var projectile_scene : PackedScene

# How much hp a shot takes from the player
@export var damage : float = 1.0

# What happens when the player reflects the shots. Off = they can't be reflected
@export var reflect : RewindableProjectile.Reflect = RewindableProjectile.Reflect.STRAIGHT

# 0 = right, -90 = up, 180 = left
@export_range(-180.0, 180.0, 1.0, "suffix:°") var aim_angle : float = 180.0 :
	set(value):
		aim_angle = value
		update_barrel()

# Follow the player instead of always using Aim Angle
@export var aim_at_player : bool = false

# How far it can turn away from Aim Angle to follow the player. 180 = all the way
# around. Lower it for cannons on a wall, so they never turn into the wall
@export_range(0.0, 180.0, 1.0, "suffix:°") var turn_limit : float = 180.0

@export_range(0.2, 10.0, 0.1, "suffix:s") var fire_delay : float = 2.0

# The barrel glows for this long before a shot. The aim is locked during it, so
# the player always has time to react
@export_range(0.0, 2.0, 0.05, "suffix:s") var warning_time : float = 0.5

# Only fires while the player is this close. 0 = always fires
@export_range(0.0, 3000.0, 10.0, "or_greater", "suffix:px") var fire_range : float = 900.0 :
	set(value):
		fire_range = value
		queue_redraw()

# Shows Fire Range as a purple circle in the editor. To see it in the running
# game too, turn on Debug > Visible Collision Shapes
@export var show_range : bool = true :
	set(value):
		show_range = value
		queue_redraw()

# 0 = can't be destroyed
@export var health : float = 3.0

# Once destroyed, it doesn't come back when the player returns to the level
@export var stays_destroyed : bool = false
@export var fire_audio : AudioStream
#endregion


#region / standard variables
var timer : float = 0.0
var is_destroyed : bool = false
var recoil_tween : Tween
var hit_tween : Tween
#endregion


#region / on-ready variables
@onready var barrel: Node2D = $Barrel

# Separate from Barrel, so the recoil doesn't change where shots come from
@onready var barrel_art: Node2D = $Barrel/Art
@onready var muzzle: Marker2D = $Barrel/Muzzle

# Typed as Area2D because DamageArea scripts don't run in the editor, and this one does
@onready var damage_area: Area2D = $DamageArea
#endregion


func _ready() -> void:
	update_barrel()
	if(Engine.is_editor_hint()):
		# Lets _notification() know when the cannon is scaled
		set_notify_transform(true)
		return

	if(was_destroyed_before()):
		queue_free()
		return

	damage_area.damage_taken.connect(_on_damage_taken)


func _notification(what : int) -> void:
	if(what == NOTIFICATION_TRANSFORM_CHANGED):
		queue_redraw()


func _draw() -> void:
	draw_range()


func _physics_process(delta: float) -> void:
	if(Engine.is_editor_hint() || is_destroyed):
		return

	var is_warning : bool = timer >= fire_delay - warning_time

	# Once the warning started the shot always comes, even if the player leaves
	if(!is_warning):
		var player : Player = get_target()
		if(player == null):
			timer = 0
			return

		if(aim_at_player):
			var target : Vector2 = player.global_position + PLAYER_CENTER
			barrel.global_rotation = (target - barrel.global_position).angle()
			limit_turn()

	timer += delta
	update_warning()

	if(timer >= fire_delay):
		timer = 0
		update_warning()
		fire()


# Draws the area the player has to be in for the cannon to fire.
# It matches the distance check in get_target()
func draw_range() -> void:
	# 0 = always fires, so there is no edge to show
	if(!show_range || fire_range <= 0):
		return

	if(!Engine.is_editor_hint() && !get_tree().debug_collisions_hint):
		return

	# fire_range is measured in the level's pixels, so cancel out the cannon's scale
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / global_scale)
	draw_circle(Vector2.ZERO, fire_range, Color(RANGE_COLOR, RANGE_FILL_ALPHA))
	draw_arc(Vector2.ZERO, fire_range, 0.0, TAU, 128, RANGE_COLOR, RANGE_LINE_WIDTH, true)


# The player, or null if there is nobody to shoot at
func get_target() -> Player:
	var player : Player = get_tree().get_first_node_in_group("Player")
	if(player == null || player.hp <= 0):
		return null

	if(fire_range > 0 && global_position.distance_to(player.global_position) > fire_range):
		return null

	return player


func fire() -> void:
	var projectile : RewindableProjectile = projectile_scene.instantiate()

	# A sibling and not a child, so shots stay when the cannon is destroyed
	add_sibling(projectile)

	# Ignore the parent's movement and rotation, so shots fly straight even when the
	# cannon is attached to something like a moving platform
	projectile.top_level = true
	projectile.global_position = muzzle.global_position

	projectile.attack_area.damage = damage
	projectile.shooter = self
	projectile.reflect = reflect

	# Until the player has learned to reflect, shots slow down near them.
	# All cannons share this value, so it counts the first shots ever
	projectile.is_tutorial_shot = projectile.can_be_rewound && !SaveManager.persistent_data.get(
		RewindableProjectile.TUTORIAL_DONE_KEY, false)

	projectile.launch(Vector2.from_angle(barrel.global_rotation))

	if(fire_audio):
		Audio.play_spatial_sound(fire_audio, muzzle.global_position)

	if(recoil_tween):
		recoil_tween.kill()

	barrel_art.position.x = -RECOIL
	recoil_tween = create_tween()
	recoil_tween.tween_property(barrel_art, "position:x", 0.0, 0.25)


func update_barrel() -> void:
	# Inspector values load before the child nodes are ready
	if(!is_node_ready()):
		return
	barrel.rotation_degrees = aim_angle


# Turns the barrel back if it went further than Turn Limit
func limit_turn() -> void:
	var middle : float = deg_to_rad(aim_angle)
	var limit : float = deg_to_rad(turn_limit)
	var turn : float = clampf(angle_difference(middle, barrel.rotation), -limit, limit)
	barrel.rotation = middle + turn


# Fades the barrel to the same color as the shot
func update_warning() -> void:
	var strength : float = 0.0
	if(warning_time > 0):
		strength = clampf((timer - (fire_delay - warning_time)) / warning_time, 0.0, 1.0)
	barrel_art.modulate = Color.WHITE.lerp(Color("#FF8C80"), strength)


# Rewound shots and the player's sword both end up here
func _on_damage_taken(attack_area : AttackArea) -> void:
	if(is_destroyed):
		return

	VisualEffects.hit_dust(damage_area.global_position)
	if(hit_tween):
		hit_tween.kill()

	modulate = Color(2, 2, 2)
	hit_tween = create_tween()
	hit_tween.tween_property(self, "modulate", Color.WHITE, 0.2)

	if(health <= 0):
		return

	health -= attack_area.damage
	if(health <= 0):
		destroy()


func destroy() -> void:
	is_destroyed = true
	if(stays_destroyed):
		SaveManager.persistent_data[unique_name()] = "destroyed"

	destroyed.emit()

	if(hit_tween):
		hit_tween.kill()

	var tween : Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)


# True if it was destroyed on an earlier visit, so it doesn't come back. Also used by switch.gd
func was_destroyed_before() -> bool:
	return stays_destroyed && SaveManager.persistent_data.get(unique_name(), "") == "destroyed"


# An ID for the save file, made from the level and where this cannon sits in it.
# Renaming or re-parenting a cannon gives it a new ID
func unique_name() -> String:
	return ResourceUID.path_to_uid(owner.scene_file_path) + "/" + str(owner.get_path_to(self))
