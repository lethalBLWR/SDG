class_name FootFog extends Node2D
# Low fog that follows the player's feet. Put foot_fog.tscn in any level that
# should have it. The look (color, drift, cloud size) is on the Fog node's material.


#region / export variables
# How fast the fog moves to a new floor height (bigger = faster)
@export var height_follow_speed : float = 8.0

# How fast the fog fades in and out (bigger = faster)
@export var fade_speed : float = 4.0

# How strong the fog is while the player is in the air (0 = gone, 1 = full)
@export_range(0.0, 1.0, 0.05) var air_strength : float = 0.35
#endregion


#region / standard variables
var player : Player = null
var strength : float = 0.0

# The height of the last floor the player stood on
var floor_y : float = 0.0
#endregion


#region / on-ready variables
@onready var fog : ColorRect = $Fog
#endregion


func _ready() -> void:
	fog.material.set_shader_parameter("strength", 0.0)


func _physics_process(delta: float) -> void:
	# The player is moved between levels, so look for them until they show up
	if(!is_instance_valid(player)):
		player = get_tree().get_first_node_in_group("Player") as Player
		if(!player):
			return

		floor_y = player.global_position.y
		global_position = Vector2(player.global_position.x, floor_y)
		reset_physics_interpolation()

	var target_strength : float = air_strength
	if(player.is_on_floor()):
		# Remember this floor so the fog can slide to it
		floor_y = player.global_position.y
		target_strength = 1.0

	# The player's origin is at their feet. Only x follows them in the air,
	# so the fog stays on the ground when they jump
	global_position.x = player.global_position.x
	global_position.y = lerpf(global_position.y, floor_y, 1.0 - exp(-height_follow_speed * delta))

	strength = lerpf(strength, target_strength, 1.0 - exp(-fade_speed * delta))
	fog.material.set_shader_parameter("strength", strength)
