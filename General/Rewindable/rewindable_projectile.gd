class_name RewindableProjectile extends Rewindable
# Flies in a straight line and hurts the player. A rewind sends it where the player
# aims, or back the way it came, and from then on it hurts enemies instead
#
# The first shots a player ever sees slow down near them and show the reflect button.
# That stops after one successful reflect, or after TUTORIAL_MAX_SHOTS slowed shots


#region / constant variables
# Where the tutorial's progress is kept in SaveManager.persistent_data
const TUTORIAL_DONE_KEY : String = "reflect_tutorial_done"
const TUTORIAL_SHOTS_KEY : String = "reflect_tutorial_shots"

const TUTORIAL_MAX_SHOTS : int = 5

# 0.1 = 10% of the normal speed
const TUTORIAL_SPEED : float = 0.1

# How close to the player it slows down. Has to be close enough that the shot, back at
# full speed, reaches the barrier before Active Time in rewind.gd runs out
const TUTORIAL_DISTANCE : float = 150.0

# Further away than this, the player ran from the shot, so it speeds up again
const TUTORIAL_LEAVE_DISTANCE : float = 225.0

# How far off a shot can be and still touch the barrier (half its size + the shot's
# radius). Shots that will miss don't use up a try
const TUTORIAL_HIT_SIZE : Vector2 = Vector2(40, 69)
#endregion


#region / export variables
@export var speed : float = 350.0

# Removed after this long, so missed shots don't fly forever
@export_range(0.5, 20.0, 0.5, "suffix:s") var lifetime : float = 6.0

@export_group("After Rewind")
@export var rewound_damage : float = 1.0

# 1 = same speed as before, 2 = twice as fast
@export var rewound_speed_multiplier : float = 1.0

# Aiming this close to the way it came sends it exactly back, so running towards a
# cannon still hits it. Keep it under 22.5, or it covers the diagonals too
@export_range(0.0, 22.0, 0.5, "suffix:°") var return_assist : float = 20.0

# What it can hurt after being sent back. Layer 6 is Enemy
@export_flags_2d_physics var rewound_targets : int = 32
#endregion


#region / standard variables
var velocity : Vector2 = Vector2.ZERO
var time_left : float = 0.0

# Set by the cannon. Turned off once this shot had its slow moment
var is_tutorial_shot : bool = false
var is_slowed : bool = false
var tutorial_prompt : TutorialPrompt

# The one shot that is slowed right now, or null. static = every shot shares it, so
# shots that arrive together can't use up all the tries at once
static var slowed_shot : RewindableProjectile
#endregion


#region / on-ready variables
@onready var attack_area: AttackArea = $AttackArea
#endregion


func _ready() -> void:
	super()

	# Hit the ground and walls (layer 1)
	set_collision_mask_value(1, true)
	time_left = lifetime
	body_entered.connect(_on_wall_hit)

	# AttackArea deals the damage by itself, this only removes the projectile after
	attack_area.area_entered.connect(_on_attack_area_entered)

	# AttackArea starts turned off, because swords only hit during a swing
	attack_area.set_active(true)


# Called by whatever fires it
func launch(direction : Vector2) -> void:
	velocity = direction.normalized() * speed


func _physics_process(delta: float) -> void:
	if(is_tutorial_shot):
		update_tutorial()

	# Only the shot slows down, the player and everything else keep their speed
	if(is_slowed):
		delta *= TUTORIAL_SPEED

	position += velocity * delta

	time_left -= delta
	if(time_left <= 0):
		queue_free()


# Also runs when the level changes, so the prompt never stays on the screen
func _exit_tree() -> void:
	stop_tutorial()


# Decides when the shot slows down, and when it goes back to normal
func update_tutorial() -> void:
	var player : Player = get_tree().get_first_node_in_group("Player")
	if(player == null || player.hp <= 0 || !player.rewind):
		stop_tutorial()
		return

	var barrier : RewindArea = player.damage_area.barrier
	var to_player : Vector2 = barrier.global_position - global_position

	if(is_slowed):
		# visible = the barrier is up. Full speed again, or the barrier would be gone
		# before the slow shot gets there
		var has_passed : bool = velocity.dot(to_player) < 0
		if(barrier.visible || has_passed || to_player.length() > TUTORIAL_LEAVE_DISTANCE):
			stop_tutorial()
	elif(slowed_shot == null && !barrier.visible
		&& to_player.length() <= TUTORIAL_DISTANCE && will_hit(to_player)):
		start_tutorial()


# True if flying straight on brings it to the barrier
func will_hit(to_player : Vector2) -> bool:
	var flight : Vector2 = velocity.normalized()
	var distance_ahead : float = flight.dot(to_player)
	if(distance_ahead <= 0):
		return false

	# How far it is from the player at its closest point
	var miss : Vector2 = (to_player - flight * distance_ahead).abs()
	return miss.x <= TUTORIAL_HIT_SIZE.x && miss.y <= TUTORIAL_HIT_SIZE.y


func start_tutorial() -> void:
	# Another shot may have finished the tutorial while this one was flying
	if(SaveManager.persistent_data.get(TUTORIAL_DONE_KEY, false)):
		is_tutorial_shot = false
		return

	is_slowed = true
	slowed_shot = self

	# int() because numbers come back from the save file as floats
	var shots_seen : int = int(SaveManager.persistent_data.get(TUTORIAL_SHOTS_KEY, 0)) + 1
	SaveManager.persistent_data[TUTORIAL_SHOTS_KEY] = shots_seen

	# This was the last try. It still slows down, but no shot after it does
	if(shots_seen >= TUTORIAL_MAX_SHOTS):
		SaveManager.persistent_data[TUTORIAL_DONE_KEY] = true

	# Never added to the level, it only tells input_hints.gd what to show
	tutorial_prompt = TutorialPrompt.new()
	tutorial_prompt.text = "Reflect"
	tutorial_prompt.actions = ["rewind"]
	tutorial_prompt.arrow_scale = 1.45
	tutorial_prompt.icon_scale = 1.5
	Messages.tutorial_prompt_entered.emit(tutorial_prompt)


# Back to full speed. Does nothing if the shot isn't slowed
func stop_tutorial() -> void:
	if(!is_slowed):
		return

	# Each shot only slows down once
	is_slowed = false
	is_tutorial_shot = false
	slowed_shot = null

	Messages.tutorial_prompt_exited.emit(tutorial_prompt)
	tutorial_prompt.free()


func _on_rewound(_direction : Vector2, aim : Vector2) -> void:
	# The player knows how to reflect now, so no more slow shots
	SaveManager.persistent_data[TUTORIAL_DONE_KEY] = true
	stop_tutorial()
	is_tutorial_shot = false

	velocity = get_rewound_direction(aim) * velocity.length() * rewound_speed_multiplier
	time_left = lifetime

	attack_area.damage = rewound_damage
	attack_area.collision_mask = rewound_targets
	queue_redraw()


func get_rewound_direction(aim : Vector2) -> Vector2:
	var way_back : Vector2 = -velocity.normalized()

	if(aim == Vector2.ZERO):
		return way_back

	# Keys and sticks only. The mouse always goes where the cursor is
	if(!has_exact_aim && absf(aim.angle_to(way_back)) <= deg_to_rad(return_assist)):
		return way_back

	return aim.normalized()


func _on_attack_area_entered(area : Area2D) -> void:
	# Just reflected off the player, so it isn't after them anymore
	if(is_rewound && !(area.collision_layer & rewound_targets)):
		return

	if(area is DamageArea):
		queue_free()


func _on_wall_hit(_body : Node2D) -> void:
	queue_free()


# Placeholder look until there is a sprite set as the Tint Target
func _draw() -> void:
	if(tint_target):
		return
	draw_circle(Vector2.ZERO, 12.0, Color(current_color(), 0.35))
	draw_arc(Vector2.ZERO, 12.0, 0.0, TAU, 24, current_color(), 3.0, true)
