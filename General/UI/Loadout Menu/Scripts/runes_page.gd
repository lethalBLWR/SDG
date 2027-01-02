class_name RunesPage extends Control
# A place for every rune, and a row of the ones that are attached. A place stays empty until
# its rune is found, and then the rune fades in the next time this page is opened


#region / constant variables
const RUNE_BUTTON : PackedScene = preload("res://General/UI/Loadout Menu/GearButton.tscn")
const SLOT_COUNT : int = 20

const SLOT_SIZE : Vector2 = Vector2(330, 116)
const ATTACHED_ICON_SIZE : Vector2 = Vector2(72, 72)

# When several runes are new, each one waits this long after the one before it
const TIME_BETWEEN_RUNES : float = 0.35
#endregion


#region / standard variables
var player : Player

# The button of every rune
var slots : Dictionary[RuneData, GearButton] = {}
#endregion


#region / on-ready variables
@onready var attached_row: HBoxContainer = %AttachedRow
@onready var nothing_label: Label = %NothingAttachedLabel
@onready var rune_grid: GridContainer = %RuneGrid
@onready var description_label: Label = %RuneDescription
#endregion


func set_up(new_player : Player) -> void:
	player = new_player

	for i in SLOT_COUNT:
		var slot : GearButton = RUNE_BUTTON.instantiate()
		rune_grid.add_child(slot)
		slot.custom_minimum_size = SLOT_SIZE
		slot.show_empty("Rune not found")

		# More places than there are runes
		if(i >= player.runes.all_runes.size()):
			continue

		var rune : RuneData = player.runes.all_runes[i]
		slots[rune] = slot
		slot.toggled.connect(_on_rune_toggled.bind(rune))
		slot.hovered.connect(show_description.bind(rune))

		# New ones stay hidden until reveal_new_runes()
		if(player.runes.is_owned(rune) && !player.runes.is_new(rune)):
			slot.show_gear(rune.icon, rune.rune_name)
			slot.set_pressed_no_signal(player.runes.attached.has(rune))

	update_attached_row()


# Called when this page opens, so the player is always looking when a rune fades in
func reveal_new_runes() -> void:
	var delay : float = 0.0

	for rune in slots:
		if(!player.runes.is_new(rune)):
			continue

		slots[rune].fade_in_gear(rune.icon, rune.rune_name, delay)
		player.runes.mark_seen(rune)
		delay += TIME_BETWEEN_RUNES


func _on_rune_toggled(is_on : bool, rune : RuneData) -> void:
	player.runes.set_attached(rune, is_on)
	update_attached_row()


func update_attached_row() -> void:
	for old_icon in attached_row.get_children():
		attached_row.remove_child(old_icon)
		old_icon.queue_free()

	for rune in player.runes.attached:
		var icon : TextureRect = TextureRect.new()
		icon.texture = rune.icon
		icon.custom_minimum_size = ATTACHED_ICON_SIZE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		attached_row.add_child(icon)

	nothing_label.visible = player.runes.attached.is_empty()


func show_description(rune : RuneData) -> void:
	description_label.text = rune.description
