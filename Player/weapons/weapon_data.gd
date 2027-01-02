class_name WeaponData extends Resource
# What one weapon looks like and how it hits. Make a new one by right clicking the
# FileSystem > Create New > Resource > WeaponData.
# It doesn't say if hits give sand or ephemera, that depends on the slot it's
# equipped in (see player_weapons.gd). That way a weapon can be paired with itself


#region / export variables
@export var weapon_name : String = ""
@export_multiline var description : String = ""

# The picture in the save point's weapon menu, and of the pickup in a level
@export var icon : Texture2D

# Can this weapon be in both slots at the same time?
@export var can_pair_with_itself : bool = false

@export_group("Attack")
@export var damage : float = 1.0

# 1 = normal speed, 2 = twice as fast
@export_range(0.25, 4.0, 0.05) var swing_speed : float = 1.0

@export_group("Resources")
# What one hit gives. Only one of these is used, depending on the slot the weapon is in
@export var sand_per_hit : float = 8.5
@export var ephemera_per_hit : float = 8.5

@export_group("Hitbox")
# Reaches down to the floor, so a standing swing also hits low enemies
@export var hitbox_size : Vector2 = Vector2(127.75, 78)
@export var hitbox_offset : Vector2 = Vector2(61.125, -40.25)

@export_group("Look")
# The swing animation goes through one row of this sprite sheet, from left to right
@export var texture : Texture2D
@export var hframes : int = 9

# 1 = the same size as the other weapons. Only the picture, the hitbox is set above
@export_range(0.5, 3.0, 0.05) var sprite_scale : float = 1.0

# How many rows the sheet has, and which one is this weapon. The first row is 0
@export var sheet_rows : int = 8
@export var sheet_row : int = 0

# The picture where the weapon is held still, for the statues. The first picture is 0
@export var still_picture : int = 0

# Draws the swing behind the player, like a cape on their back
@export var behind_player : bool = false

# Goes on the player's sprite while this weapon is in hand, like the glass armor
@export var player_material : ShaderMaterial
#endregion


# The file's name without .tres, like "idols_brand". Saves use this to remember the weapon, so
# renaming the file makes old saves forget it
func get_id() -> String:
	return resource_path.get_file().get_basename()
