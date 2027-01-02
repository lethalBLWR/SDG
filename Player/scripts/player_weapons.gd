class_name PlayerWeapons extends Node
# The two equipped weapons and which one is in hand. The slot decides what hits give:
# the first one gives sand, the second one gives ephemera


enum Slot { SAND, EPHEMERA }


#region / export variables
# The two weapons the player starts with. The first one is also the only weapon they can use
# until they have the weapon swap ability
@export var sand_weapon : WeaponData
@export var ephemera_weapon : WeaponData

# Every weapon in the game, in the order the save point's menu shows them
@export var all_weapons : Array[WeaponData] = []

@export_group("Placeholder Look")
# Tints the sword, so two of the same weapon can be told apart
@export var sand_color : Color = Color("#FFD27A")
@export var ephemera_color : Color = Color("#B9A5FF")
#endregion


#region / standard variables
# The weapon the next swing will use
var current_slot : Slot = Slot.SAND

# The weapon of the swing that is happening now. Swapping doesn't change it, so a hit
# always gives what the swing started with
var swing_slot : Slot = Slot.SAND

# The two weapons from the Inspector, because the ones above change in the save point's menu
var starting_sand_weapon : WeaponData
var starting_ephemera_weapon : WeaponData
#endregion


#region / on-ready variables
@onready var player: Player = get_parent()
@onready var attack_area: AttackArea = $"../AttackArea"
@onready var attack_sprite: Sprite2D = %AttackSprite2D
@onready var player_sprite: Sprite2D = $"../Sprite2D"
@onready var kairomancy: Kairomancy = %Kairomancy
#endregion


func _ready() -> void:
	starting_sand_weapon = sand_weapon
	starting_ephemera_weapon = ephemera_weapon

	# A level's extra player gets deleted (see player.gd), so it can't change the HUD
	if(get_tree().get_first_node_in_group("Player") == get_parent()):
		Messages.player_weapon_swapped.emit(current_slot)

	update_player_look()


func swap() -> void:
	if(current_slot == Slot.SAND):
		equip(Slot.EPHEMERA)
	else:
		equip(Slot.SAND)


# Puts the weapon of this slot in hand. Also used when a save is loaded
func equip(slot : Slot) -> void:
	current_slot = slot
	Messages.player_weapon_swapped.emit(current_slot)
	update_player_look()


func update_player_look() -> void:
	player_sprite.material = get_weapon(current_slot).player_material


func get_weapon(slot : Slot) -> WeaponData:
	# Without the ability there is only the default sword
	if(!player.weapon_swap):
		return starting_sand_weapon

	if(slot == Slot.SAND):
		return sand_weapon

	return ephemera_weapon


#region // Owning and choosing weapons
# Kept in persistent_data, so a weapon that was found but never saved is lost on a reload
func is_owned(weapon : WeaponData) -> bool:
	if(weapon == starting_sand_weapon || weapon == starting_ephemera_weapon):
		return true

	return SaveManager.persistent_data.has("owned_" + weapon.get_id())


func unlock(weapon : WeaponData) -> void:
	SaveManager.persistent_data["owned_" + weapon.get_id()] = "acquired"


func get_owned_weapons() -> Array[WeaponData]:
	var owned : Array[WeaponData] = []
	for weapon in all_weapons:
		if(is_owned(weapon)):
			owned.append(weapon)

	return owned


# Puts a weapon in one of the two slots (see weapons_page.gd)
func choose(slot : Slot, weapon : WeaponData) -> void:
	var old_weapon : WeaponData = get_weapon(slot)

	if(slot == Slot.SAND):
		# It's already in the other slot, so the two weapons trade places
		if(weapon == ephemera_weapon && !weapon.can_pair_with_itself):
			ephemera_weapon = old_weapon

		sand_weapon = weapon
	else:
		if(weapon == sand_weapon && !weapon.can_pair_with_itself):
			sand_weapon = old_weapon

		ephemera_weapon = weapon

	update_player_look()


# Called when a save is loaded. Saves from before this menu have no weapons in them, so they
# get the starting ones
func load_weapons(sand_id : String, ephemera_id : String) -> void:
	sand_weapon = find_owned_weapon(sand_id, starting_sand_weapon)
	ephemera_weapon = find_owned_weapon(ephemera_id, starting_ephemera_weapon)


func find_owned_weapon(id : String, fallback : WeaponData) -> WeaponData:
	for weapon in get_owned_weapons():
		if(weapon.get_id() == id):
			return weapon

	return fallback
#endregion


# Called at the start of every swing (see attack.gd). Sets up the sword and its hitbox,
# and returns the weapon that is being swung
func start_swing() -> WeaponData:
	swing_slot = current_slot

	var weapon : WeaponData = get_weapon(swing_slot)
	attack_area.damage = weapon.damage * kairomancy.get_damage_multiplier()
	attack_area.hitbox_size = weapon.hitbox_size
	attack_area.hitbox_offset = weapon.hitbox_offset

	attack_sprite.texture = weapon.texture
	attack_sprite.hframes = weapon.hframes
	attack_sprite.show_behind_parent = weapon.behind_player

	# Only use this weapon's row of the sheet
	var row_size : Vector2 = weapon.texture.get_size() / Vector2(1, weapon.sheet_rows)
	attack_sprite.region_enabled = true
	attack_sprite.region_rect = Rect2(Vector2(0, row_size.y * weapon.sheet_row), row_size)

	if(swing_slot == Slot.SAND):
		attack_sprite.modulate = sand_color
	else:
		attack_sprite.modulate = ephemera_color

	return weapon
