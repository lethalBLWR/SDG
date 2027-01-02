class_name GearButton extends Button
# One weapon or rune in the save point's menu: a picture with a name next to it


# The mouse is on it, or a controller selected it
signal hovered


#region / constant variables
const FADE_TIME : float = 0.9
const CARD_ICON_SIZE : Vector2 = Vector2(120, 120)
const CARD_FONT_SIZE : int = 26
#endregion


#region / on-ready variables
@onready var gear: BoxContainer = %Gear
@onready var icon_rect: TextureRect = %IconRect
@onready var name_label: Label = %NameLabel
@onready var empty_label: Label = %EmptyLabel
#endregion


func _ready() -> void:
	focus_entered.connect(hovered.emit)
	mouse_entered.connect(_on_mouse_entered)


# Nothing here yet, so it can't be pressed or selected
func show_empty(text_to_show : String) -> void:
	gear.visible = false
	empty_label.visible = true
	empty_label.text = text_to_show
	lock()


func show_gear(new_icon : Texture2D, gear_name : String) -> void:
	icon_rect.texture = new_icon
	name_label.text = gear_name

	gear.visible = true
	gear.modulate.a = 1.0
	empty_label.visible = false
	unlock()


# The name goes under a bigger picture instead of next to it
func use_card_layout() -> void:
	gear.vertical = true
	icon_rect.custom_minimum_size = CARD_ICON_SIZE
	name_label.add_theme_font_size_override("font_size", CARD_FONT_SIZE)


# Can be pressed right away, so the player never has to wait for the animation
func fade_in_gear(new_icon : Texture2D, gear_name : String, delay : float) -> void:
	show_gear(new_icon, gear_name)
	gear.modulate.a = 0.0
	empty_label.visible = true

	var tween : Tween = create_tween()
	tween.tween_interval(delay)
	tween.tween_property(empty_label, "modulate:a", 0.0, FADE_TIME / 3)
	tween.tween_property(gear, "modulate:a", 1.0, FADE_TIME)


# Still visible, but the player can't do anything with it
func lock() -> void:
	disabled = true
	focus_mode = Control.FOCUS_NONE


func unlock() -> void:
	disabled = false
	focus_mode = Control.FOCUS_ALL


func _on_mouse_entered() -> void:
	if(!disabled):
		hovered.emit()
