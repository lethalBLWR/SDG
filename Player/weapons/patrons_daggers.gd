class_name PatronsDaggers extends Weapon
# Held backwards, one in each hand. The hands take turns: one swing each.
# Every enemy hit makes the swings faster, until the player stops hitting for a while


#region / export variables
# The fastest the swings can get. 1.75 = 1.75 times as fast
@export_range(1.0, 3.0, 0.05) var max_speed_scale : float = 1.75

# How many hits it takes to get there
@export_range(1, 50) var hits_to_max : int = 10

# All the extra speed is lost after this long without a hit
@export_range(0.1, 10.0, 0.1, "suffix:s") var reset_time : float = 2.0

# The row of the sprite sheet with the swing of the other hand
@export var other_hand_row : int = 6
#endregion


#region / standard variables
var time_left : float = 0.0

# Changes with every swing. Starts as true, so the first swing is with the front hand
var is_other_hand : bool = true
#endregion


func _process(delta : float) -> void:
	if(time_left <= 0):
		return

	time_left -= delta
	if(time_left <= 0):
		weapons.speed_scale = 1.0


func start_swing(_is_held : bool) -> void:
	is_other_hand = !is_other_hand


func get_sheet_row() -> int:
	if(is_other_hand):
		return other_hand_row

	return data.sheet_row


func on_hit(damage_area : DamageArea) -> void:
	# Walls and cannons don't count
	if(!damage_area.gives_resources):
		return

	var speed_per_hit : float = (max_speed_scale - 1.0) / hits_to_max

	# In PlayerWeapons and not here, because it makes both weapons faster
	weapons.speed_scale = minf(weapons.speed_scale + speed_per_hit, max_speed_scale)
	time_left = reset_time
