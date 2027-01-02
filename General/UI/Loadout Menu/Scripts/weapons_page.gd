class_name WeaponsPage extends Control
# Shows the two equipped weapons, and every weapon the player has found. Pick one of the two
# slots first, then the weapon that should go in it


#region / constant variables
const WEAPON_BUTTON : PackedScene = preload("res://General/UI/Loadout Menu/GearButton.tscn")
#endregion


#region / standard variables
var player : Player

# The slot that the next picked weapon goes in
var selected_slot : PlayerWeapons.Slot = PlayerWeapons.Slot.SAND
#endregion


#region / on-ready variables
@onready var sand_slot: Control = %SandSlot
@onready var ephemera_slot: Control = %EphemeraSlot
@onready var sand_button: GearButton = %SandButton
@onready var ephemera_button: GearButton = %EphemeraButton
@onready var sand_title: Label = %SandTitle

@onready var owned_section: Control = %OwnedSection
@onready var owned_list: HBoxContainer = %OwnedList
@onready var description_label: Label = %WeaponDescription
#endregion


func set_up(new_player : Player) -> void:
	player = new_player

	sand_button.pressed.connect(select_slot.bind(PlayerWeapons.Slot.SAND))
	ephemera_button.pressed.connect(select_slot.bind(PlayerWeapons.Slot.EPHEMERA))
	sand_button.hovered.connect(show_slot_description.bind(PlayerWeapons.Slot.SAND))
	ephemera_button.hovered.connect(show_slot_description.bind(PlayerWeapons.Slot.EPHEMERA))

	# Without the ability, the page is only the default sword and nothing can be changed
	if(!player.weapon_swap):
		ephemera_slot.visible = false
		owned_section.visible = false
		sand_title.text = "Weapon"

		update_slots()
		sand_button.lock()
		show_slot_description(PlayerWeapons.Slot.SAND)
		return

	for weapon in player.weapons.get_owned_weapons():
		var button : GearButton = WEAPON_BUTTON.instantiate()
		owned_list.add_child(button)
		button.show_gear(weapon.icon, weapon.weapon_name)
		button.use_card_layout()

		# These only react to a press, they don't stay on like the slots and the runes
		button.toggle_mode = false
		button.pressed.connect(_on_weapon_picked.bind(weapon))
		button.hovered.connect(show_description.bind(weapon))

	update_slots()
	sand_button.button_pressed = true
	show_slot_description(PlayerWeapons.Slot.SAND)


func update_slots() -> void:
	var sand_weapon : WeaponData = player.weapons.get_weapon(PlayerWeapons.Slot.SAND)
	var ephemera_weapon : WeaponData = player.weapons.get_weapon(PlayerWeapons.Slot.EPHEMERA)

	sand_button.show_gear(sand_weapon.icon, sand_weapon.weapon_name)
	ephemera_button.show_gear(ephemera_weapon.icon, ephemera_weapon.weapon_name)


# Goes to the list right away, because picking a weapon is always the next step
func select_slot(slot : PlayerWeapons.Slot) -> void:
	selected_slot = slot
	owned_list.get_child(0).grab_focus()


func _on_weapon_picked(weapon : WeaponData) -> void:
	player.weapons.choose(selected_slot, weapon)
	update_slots()

	# Back to the slot that just changed
	if(selected_slot == PlayerWeapons.Slot.SAND):
		sand_button.grab_focus()
	else:
		ephemera_button.grab_focus()

	show_description(weapon)


func show_slot_description(slot : PlayerWeapons.Slot) -> void:
	show_description(player.weapons.get_weapon(slot))


func show_description(weapon : WeaponData) -> void:
	description_label.text = weapon.description
