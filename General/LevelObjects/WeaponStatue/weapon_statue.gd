@tool
class_name WeaponStatue extends Area2D
# A statue that carries a weapon. The player takes it with the interact button, and it goes
# in the slot that is in hand. After that the statue is empty, but it still works: use it
# with the other weapon in hand to move this weapon to the other slot.
# Without the weapon swap ability the player can take it, but not use it yet.
#
# To make one for another weapon, set the Weapon in the Inspector and move the
# WeaponSprite into the statue's hands


#region / export variables
@export var weapon : WeaponData :
	set(value):
		weapon = value
		update_weapon_sprite()
#endregion


#region / constant variables
const TEXT_FADE_TIME : float = 0.25
const TAKE_TIME : float = 0.4

# How far the weapon floats up while it is being taken
const TAKE_HEIGHT : float = 40.0

const TAKE_AUDIO : AudioStream = preload("res://Assets/audio/world/ability_acquire.wav")
#endregion


#region / standard variables
var text_tween : Tween
#endregion


#region / on-ready variables
@onready var weapon_sprite: Sprite2D = %WeaponSprite
@onready var words: Control = %Words
@onready var name_label: Label = %NameLabel
@onready var description_label: Label = %DescriptionLabel
@onready var slot_label: Label = %SlotLabel
#endregion


func _ready() -> void:
	update_weapon_sprite()

	if(Engine.is_editor_hint()):
		return

	if(weapon == null):
		push_warning("%s has no weapon" % name)
		return

	name_label.text = weapon.weapon_name
	description_label.text = weapon.description
	words.modulate.a = 0.0
	weapon_sprite.visible = !SaveManager.persistent_data.has("owned_" + weapon.get_id())

	var listener : InteractListener = InteractListener.new()
	listener.interacted.connect(_on_player_interacted)
	listener.player_entered.connect(_on_player_entered)
	listener.player_exited.connect(fade_words.bind(0.0))
	add_child(listener)
	listener.watch(self)

	# The text says which slot the weapon goes in, and that changes with the weapon in hand
	Messages.player_weapon_swapped.connect(_on_weapon_swapped)


# Shows the weapon held still, also in the editor
func update_weapon_sprite() -> void:
	# The Inspector values load before the child nodes are ready
	if(!is_node_ready()):
		return

	if(weapon == null || weapon.texture == null):
		weapon_sprite.texture = null
		return

	var picture_size : Vector2 = weapon.texture.get_size() / Vector2(weapon.hframes, weapon.sheet_rows)
	weapon_sprite.texture = weapon.texture
	weapon_sprite.region_enabled = true
	weapon_sprite.region_rect = Rect2(picture_size * Vector2(weapon.still_picture, weapon.sheet_row), picture_size)


func _on_player_entered(player : Player) -> void:
	update_slot_text(player)
	fade_words(1.0)


func _on_player_interacted(player : Player) -> void:
	var weapons : PlayerWeapons = player.weapons
	var is_new : bool = !weapons.is_owned(weapon)

	if(is_new):
		weapons.unlock(weapon)
		Audio.play_spatial_sound(TAKE_AUDIO, weapon_sprite.global_position)
		play_take_animation()

	# Can't be used yet, or is already in hand
	elif(!player.weapon_swap || weapons.get_weapon(weapons.current_slot) == weapon):
		Audio.ui_error()
		return

	else:
		Audio.ui_success()

	if(player.weapon_swap):
		weapons.choose(weapons.current_slot, weapon)

	update_slot_text(player)


func _on_weapon_swapped(_slot : PlayerWeapons.Slot) -> void:
	# This also runs while the player is still being set up, or far away from the statue
	var player : Player = get_tree().get_first_node_in_group("Player")
	if(player && player.is_node_ready()):
		update_slot_text(player)


func play_take_animation() -> void:
	var tween : Tween = create_tween().set_parallel()
	tween.tween_property(weapon_sprite, "position:y", weapon_sprite.position.y - TAKE_HEIGHT, TAKE_TIME)
	tween.tween_property(weapon_sprite, "modulate:a", 0.0, TAKE_TIME)


# Tells the player what the interact button will do, or where the weapon is now
func update_slot_text(player : Player) -> void:
	var weapons : PlayerWeapons = player.weapons

	if(!player.weapon_swap):
		if(weapons.is_owned(weapon)):
			slot_label.text = "Needs Weapon Swap"
		else:
			slot_label.text = "Take"

		return

	var slot_name : String = "sand"
	if(weapons.current_slot == PlayerWeapons.Slot.EPHEMERA):
		slot_name = "ephemera"

	if(weapons.get_weapon(weapons.current_slot) == weapon):
		slot_label.text = "Equipped as your %s weapon" % slot_name
	elif(weapons.is_owned(weapon)):
		slot_label.text = "Equip as your %s weapon" % slot_name
	else:
		slot_label.text = "Take as your %s weapon" % slot_name


func fade_words(amount : float) -> void:
	if(text_tween):
		text_tween.kill()

	text_tween = create_tween()
	text_tween.tween_property(words, "modulate:a", amount, TEXT_FADE_TIME)
