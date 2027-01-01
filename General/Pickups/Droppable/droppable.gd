@icon("res://Assets/icons/loot_drop.svg")
@abstract
class_name Droppable extends CharacterBody2D
# Anything that can pop out of an enemy or a breakable and be picked up. This class handles
# the movement and the pickup. What the item gives the player goes in collect(), in a script
# that extends this one (see currency_coin.gd).
#
# The scene needs its own CollisionShape2D to land on the ground, and an Area2D with the
# unique name %PickupArea that looks for the player


#region / constant variables
# Landing slower than this stops the item, so it doesn't make tiny bounces forever
const STOP_SPEED : float = 60.0

# How much the ground has to point up to count as a floor. -1 = completely flat
const FLOOR_NORMAL : float = -0.7

# An item that fell this far is out of the level, so it gets deleted
const FALL_LIMIT : float = 4000.0
#endregion


#region / export variables
@export var pickup_audio : AudioStream

# Seconds before it can be picked up, so the player gets to see it pop out first
@export var pickup_delay : float = 0.4

@export_group("Launch")
@export var launch_speed : float = 380.0
# The fastest it can go to the left or right
@export var launch_spread : float = 160.0

@export_group("Bounce")
# How much speed is kept after a bounce. 0 = none, 1 = all of it
@export_range(0.0, 1.0, 0.05) var bounce_amount : float = 0.45
@export_range(0.0, 1.0, 0.05) var bounce_amount_x : float = 0.75

@export_group("Magnet")
@export var has_magnet : bool = true
@export var magnet_range : float = 170.0
# Gets faster every second, so even a dashing player can't outrun it
@export var magnet_acceleration : float = 2600.0
#endregion


#region / standard variables
var age : float = 0.0
var distance_fallen : float = 0.0
var is_collected : bool = false

# The player it is flying to. Empty until they are close enough
var magnet_target : Player
var magnet_speed : float = 0.0
#endregion


#region / on-ready variables
@onready var pickup_area : Area2D = %PickupArea
#endregion


func _ready() -> void:
	# Turned on once the delay is over. An Area2D that is turned on also notices a player who
	# was already standing in it
	pickup_area.monitoring = false
	pickup_area.body_entered.connect(_on_body_entered)


# What the player gets. Every item has to write its own
@abstract func collect(player : Player) -> void


# Called by LootDropper. An item placed in a level by hand isn't launched, it only falls
func launch() -> void:
	velocity.x = randf_range(-launch_spread, launch_spread)
	velocity.y = -launch_speed * randf_range(0.7, 1.0)


func _physics_process(delta : float) -> void:
	age += delta

	if(age >= pickup_delay):
		pickup_area.monitoring = true
		look_for_player()

	if(magnet_target):
		fly_to_player(delta)
	else:
		fall_and_bounce(delta)


func fall_and_bounce(delta : float) -> void:
	velocity += get_gravity() * delta

	var old_y : float = global_position.y
	var collision : KinematicCollision2D = move_and_collide(velocity * delta)

	distance_fallen += global_position.y - old_y
	if(distance_fallen > FALL_LIMIT):
		queue_free()
		return

	if(!collision):
		return

	var normal : Vector2 = collision.get_normal()

	# Lying on the ground. Gravity still pulls on it, so it falls if the ground disappears
	if(normal.y < FLOOR_NORMAL && velocity.y < STOP_SPEED):
		velocity = Vector2.ZERO
		return

	velocity = velocity.bounce(normal) * bounce_amount
	velocity.x *= bounce_amount_x


#region // Magnet
func look_for_player() -> void:
	if(!has_magnet || magnet_target):
		return

	var player : Player = get_tree().get_first_node_in_group("Player")
	if(player == null || player.hp <= 0):
		return

	if(global_position.distance_to(get_center(player)) <= magnet_range):
		magnet_target = player


# Ignores walls, so an item can't get stuck behind a corner
func fly_to_player(delta : float) -> void:
	# The player died or left
	if(!is_instance_valid(magnet_target) || magnet_target.hp <= 0):
		magnet_target = null
		magnet_speed = 0.0
		velocity = Vector2.ZERO
		return

	magnet_speed += magnet_acceleration * delta
	global_position = global_position.move_toward(get_center(magnet_target), magnet_speed * delta)


# The player's position is at their feet, so aim at the middle of their body instead
func get_center(player : Player) -> Vector2:
	return player.collision_stand.global_position
#endregion


func _on_body_entered(body : Node2D) -> void:
	if(is_collected || body is not Player || body.hp <= 0):
		return

	is_collected = true
	collect(body)

	if(pickup_audio):
		Audio.play_spatial_sound(pickup_audio, global_position)

	queue_free()
