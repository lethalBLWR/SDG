class_name ESAttack extends EnemyState
# One attack. Plays its animation, moves during part of it, and turns its AttackArea on
# during part of it. All the times count from the start of the attack.
# An enemy can have several of these. The one higher up in the scene tree goes first


#region / export variables
# What hurts the player. Empty if this attack only shoots

# 0 = as long as the animation. Higher repeats it, if the animation loops
@export_range(0.0, 10.0, 0.05, "suffix:s") var duration : float = 0.0

# Time to wait before using this attack again
@export_range(0.0, 20.0, 0.1, "suffix:s") var cooldown : float = 1.2

@export_group("When To Use")
# How far away the player has to be, left or right
@export_range(0.0, 2000.0, 1.0, "suffix:px") var min_range : float = 0.0
@export_range(0.0, 2000.0, 1.0, "suffix:px") var max_range : float = 120.0

# How much higher or lower the player can be
@export_range(0.0, 2000.0, 1.0, "suffix:px") var max_height : float = 110.0

@export_group("Hit")
@export_range(0.0, 10.0, 0.01, "suffix:s") var hit_start : float = 0.4
@export_range(0.0, 10.0, 0.01, "suffix:s") var hit_end : float = 0.6

@export_group("Movement")
# 0 = stands still
@export var attack_area : AttackArea
@export var attack_range : float = 100.0	
@export var move_speed : float = 0.0
@export_range(0.0, 10.0, 0.01, "suffix:s") var move_start : float = 0.4
@export_range(0.0, 10.0, 0.01, "suffix:s") var move_end : float = 0.6
#endregion


#region / standard variables
var timer : float = 0.0
var length : float = 0.0
var on_cooldown = false
var cooldown_left : float = 0.0
#endregion


# Godot's own _physics_process, because the cooldown also has to count in other states
func _physics_process(delta : float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)


# Asked by the decision engine
func can_use() -> bool:
	if(cooldown_left > 0 || !blackboard.target || !enemy.is_on_floor()):
		return false

	var distance : Vector2 = (blackboard.target.global_position - enemy.global_position).abs()
	return distance.x >= min_range && distance.x <= max_range && distance.y <= max_height


func enter() -> void:
	# Locked in, so it can't change its mind or turn around halfway
	duration = enemy.animation.current_animation_length
	timer = 0.0
	blackboard.can_decide = false
	on_cooldown = true
	enemy.velocity.x = move_speed * blackboard.dir
	
	
	face_player()
	if(attack_area):
		attack_area.flip(blackboard.dir)

	# play() alone does nothing if that animation is already playing
	enemy.animation.stop()
	enemy.play_animation(animation_name if animation_name else "attack")
	length = duration if duration > 0 else enemy.animation.current_animation_length

	# Same color as every other thing that can be reflected
	if(attack_area && attack_area.rewindable):
		enemy.sprite.modulate = Color.WHITE.lerp(attack_area.rewindable.rewindable_color, 0.5)


# With a cooldown of 0, the same attack can come twice in a row
func re_enter() -> void:
	enter()


# Also runs when it gets hit in the middle of the attack
func exit() -> void:
	timer = 0.0
	run_cooldown()
	set_hit(false)
	enemy.velocity.x = 0
	enemy.sprite.modulate = Color.WHITE

	blackboard.can_decide = true
	cooldown_left = cooldown


func physics_update(delta : float) -> void:
	timer += delta
	if(timer >= duration):
		blackboard.can_decide = true
	set_hit(is_between(hit_start, hit_end))

	# Never runs off an edge
	if(is_between(move_start, move_end) && !enemy.should_turn_around()):
		enemy.velocity.x = move_speed * blackboard.dir
	else:
		enemy.velocity.x = 0

	if(timer >= length):
		# Set here too, or it could pick this same attack again before exit() runs
		cooldown_left = cooldown


func face_player() -> void:
	if(!blackboard.target):
		return

	var distance_x : float = blackboard.target.global_position.x - enemy.global_position.x
	if(distance_x * blackboard.dir < 0):
		enemy.change_dir(signf(distance_x))


func is_between(start : float, end : float) -> bool:
	return timer >= start && timer < end


func set_hit(value : bool) -> void:
	if(attack_area && attack_area.monitoring != value):
		attack_area.set_active(value)


func can_attack() -> bool: 
	if(blackboard.distance_to_target <= attack_range && !on_cooldown):
		return true 
	
	return false


func run_cooldown() -> void:
	
	await get_tree().create_timer(cooldown).timeout
	on_cooldown = false
	pass
