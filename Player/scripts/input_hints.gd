@icon("res://Assets/icons/input_hints.svg")
class_name InputHints extends Node2D


#region / constant variables
# Width of one icon's slot in input_icons_tutorial.png. Normal icons are 13 pixels
# wide and sit in the middle of their slot, SPACE, SHIFT, ENTER and TAB fill all of it
const SLOT_WIDTH : int = 29
const ICON_WIDTH : int = 13
const ICON_HEIGHT : int = 13
const WIDE_FRAMES : Array[int] = [16, 17, 36, 37]

# The number is the icon's frame in input_icons_tutorial.png. These have to match the
# Input Map in Project Settings, so change them here if you change a control there
const HINT_MAP : Dictionary = {
	"keyboard" : {
		"interact" : 12,   # S
		"attack" : 22,     # left mouse button
		"jump" : 16,       # Space
		"dash" : 17,       # Shift
		"rewind" : 23,     # right mouse button (E works too)
		"aim" : 49,        # moving the mouse
		"heal" : 21,       # Q
		"left" : 18,       # A
		"right" : 19,      # D
		"up" : 20,         # W
		"down" : 12,       # S
		"pause" : 14,      # Esc

		"ui_accept" : 36,      # Enter
		"ui_select" : 16,      # Space
		"ui_cancel" : 14,      # Esc
		"ui_focus_next" : 37,  # Tab
		"ui_left" : 38,        # arrow keys
		"ui_right" : 39,
		"ui_up" : 13,
		"ui_down" : 40
	},
	"playstation" : {
		"interact" : 0,
		"attack" : 2,
		"jump" : 1,
		"dash" : 47,
		"rewind" : 29,
		"aim" : 45,        # every direction
		"heal" : 3,
		"left" : 24,
		"right" : 25,
		"up" : 4,
		"down" : 26,
		"pause" : 33,

		"ui_accept" : 1,
		"ui_select" : 0,
		"ui_cancel" : 3,
		"ui_left" : 41,        # left stick
		"ui_right" : 42,
		"ui_up" : 43,
		"ui_down" : 44
	},
	"xbox" : {
		"interact" : 8,
		"attack" : 7,
		"jump" : 5,
		"dash" : 46,
		"rewind" : 27,
		"aim" : 45,        # every direction
		"heal" : 6,
		"left" : 24,
		"right" : 25,
		"up" : 4,
		"down" : 26,
		"pause" : 33,

		"ui_accept" : 5,
		"ui_select" : 8,
		"ui_cancel" : 6,
		"ui_left" : 41,        # left stick
		"ui_right" : 42,
		"ui_up" : 43,
		"ui_down" : 44
	},
	"nintendo" : {
		"interact" : 7,
		"attack" : 8,
		"jump" : 6,
		"dash" : 48,
		"rewind" : 31,
		"aim" : 45,        # every direction
		"heal" : 5,
		"left" : 24,
		"right" : 25,
		"up" : 4,
		"down" : 26,
		"pause" : 34,

		"ui_accept" : 6,
		"ui_select" : 7,
		"ui_cancel" : 5,
		"ui_left" : 41,        # left stick
		"ui_right" : 42,
		"ui_up" : 43,
		"ui_down" : 44
	}
}
#endregion


#region / standard variables
var controller_type : String = "keyboard"
var current_hint : String = ""
var controller_checked : bool = false

# Every tutorial prompt the player is standing in. The newest one is shown
var active_prompts : Array[TutorialPrompt] = []
#endregion


#region / on-ready variables
@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var tutorial_row: HBoxContainer = $TutorialRow
@onready var tutorial_label: Label = $TutorialRow/Label
@onready var tutorial_arrow: TextureRect = $TutorialRow/Arrow
@onready var tutorial_icons: HBoxContainer = $TutorialRow/Icons
#endregion


func _ready() -> void:
	visible = false

	# Count the icons in the sheet, so adding more never needs a change in player.tscn
	@warning_ignore("integer_division")
	sprite_2d.hframes = sprite_2d.texture.get_width() / SLOT_WIDTH

	# Icons that are taller than the row push it up, away from the player's head
	tutorial_row.grow_vertical = Control.GROW_DIRECTION_BEGIN

	# Lets the arrow be resized
	tutorial_arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tutorial_arrow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tutorial_arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	# The row decides where its children go, so they can't be moved with position.
	# This moves the icons after the row has placed them
	tutorial_icons.offset_transform_enabled = true
	tutorial_icons.offset_transform_visual_only = true

	Messages.input_hint_changed.connect(_on_hint_changed)
	Messages.tutorial_prompt_entered.connect(_on_tutorial_prompt_entered)
	Messages.tutorial_prompt_exited.connect(_on_tutorial_prompt_exited)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	pass


func _on_joy_connection_changed(device_id : int, connected : bool) -> void:
	if(connected):
		# New controller is a different kind: check again on its next button press
		if(type_from_device(device_id) != controller_type):
			controller_checked = false
	else:
		# Controller unplugged: back to keyboard icons, check again next time
		controller_type = "keyboard"
		controller_checked = false
		refresh_hint()

	pass


func _input(event: InputEvent) -> void:
	if(event is InputEventKey || event is InputEventMouseButton):
		if(controller_type != "keyboard"):
			controller_type = "keyboard"
			controller_checked = false
			refresh_hint()
	elif((event is InputEventJoypadButton || (event is InputEventJoypadMotion && absf(event.axis_value) > 0.5)) && !controller_checked):
		controller_checked = true
		controller_type = type_from_device(event.device)
		refresh_hint()

	pass


func _on_hint_changed(hint : String) -> void:
	current_hint = hint
	refresh_hint()
	pass


func _on_tutorial_prompt_entered(prompt : TutorialPrompt) -> void:
	if(!active_prompts.has(prompt)):
		active_prompts.append(prompt)

	refresh_hint()


func _on_tutorial_prompt_exited(prompt : TutorialPrompt) -> void:
	active_prompts.erase(prompt)
	refresh_hint()


func refresh_hint() -> void:
	# Saving and switches come first, so the two hints never overlap
	var show_hint : bool = current_hint != ""
	var show_tutorial : bool = !show_hint && !active_prompts.is_empty()

	visible = show_hint || show_tutorial
	sprite_2d.visible = show_hint
	tutorial_row.visible = show_tutorial

	if(show_hint):
		sprite_2d.frame = HINT_MAP[controller_type].get(current_hint, 0)
	elif(show_tutorial):
		_fill_tutorial_row(active_prompts.back())

	pass


# Builds the "Dash -> [SHIFT]" row from the prompt's text and actions
func _fill_tutorial_row(prompt : TutorialPrompt) -> void:
	tutorial_label.text = prompt.text
	tutorial_label.visible = prompt.text != ""

	# The Look settings of the prompt: text, arrow and icons each have their own
	tutorial_label.add_theme_font_size_override("font_size", prompt.text_size)
	tutorial_arrow.custom_minimum_size = tutorial_arrow.texture.get_size() * prompt.arrow_scale
	tutorial_icons.offset_transform_position = prompt.icon_offset

	for old_icon in tutorial_icons.get_children():
		tutorial_icons.remove_child(old_icon)
		old_icon.queue_free()

	# Which entry of Combo Icon Sizes comes next
	var combo_index : int = 0

	if(prompt.icon_sheet):
		# The prompt has its own PNG
		var icons : Array[AtlasTexture] = prompt.get_sheet_icons(prompt.frames)
		for i in icons.size():
			_add_tutorial_icon(icons[i], prompt.get_icon_size(icons[i]) * prompt.get_icon_scale(i))

		for icon in prompt.get_sheet_icons(prompt.combo_frames):
			_add_tutorial_plus(prompt)
			_add_tutorial_icon(icon, prompt.get_icon_size(icon) * prompt.get_combo_icon_scale(combo_index))
			combo_index += 1
	else:
		for i in prompt.actions.size():
			_add_action_icon(prompt.actions[i], prompt.get_icon_scale(i))

	for action in prompt.combo_actions:
		if(_has_icon(action)):
			_add_tutorial_plus(prompt)
			_add_action_icon(action, prompt.get_combo_icon_scale(combo_index))

		# Also counts the ones without an icon, so the sizes match on every controller
		combo_index += 1

	for combo_text in prompt.combo_texts:
		_add_tutorial_plus(prompt)
		_add_tutorial_text(combo_text)

	tutorial_arrow.visible = prompt.text != "" && tutorial_icons.get_child_count() > 0


# Some actions have no button on a controller, like ui_focus_next
func _has_icon(action : String) -> bool:
	return HINT_MAP[controller_type].has(action)


func _add_action_icon(action : String, icon_scale : float) -> void:
	if(!_has_icon(action)):
		return

	var icon : AtlasTexture = _get_icon(HINT_MAP[controller_type][action])
	_add_tutorial_icon(icon, icon.region.size * icon_scale)


func _add_tutorial_icon(texture : Texture2D, icon_size : Vector2) -> void:
	var icon : TextureRect = TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = icon_size
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	# Big art that is made smaller looks jagged without this
	if(icon_size.y < texture.get_height()):
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

	tutorial_icons.add_child(icon)


# The [+] between the parts of a combo
func _add_tutorial_plus(prompt : TutorialPrompt) -> void:
	# Nothing in front of it to add to
	if(tutorial_icons.get_child_count() == 0):
		return

	var plus : AtlasTexture = prompt.get_plus_icon()
	_add_tutorial_icon(plus, plus.region.size * prompt.plus_scale)

	# Make its slot wider than the [+] itself, which leaves the empty space on both sides.
	# The row already puts a little space between its children, so take that off
	var row_spacing : float = tutorial_icons.get_theme_constant("separation")
	var plus_rect : TextureRect = tutorial_icons.get_child(-1)
	plus_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	plus_rect.custom_minimum_size.x += maxf(prompt.plus_spacing - row_spacing, 0) * 2


func _add_tutorial_text(words : String) -> void:
	# A copy of the first text, so the font size, color and outline always match
	var label : Label = tutorial_label.duplicate()
	label.text = words
	label.visible = true
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tutorial_icons.add_child(label)


# Cuts one icon out of the sheet, without the empty space around the small ones
func _get_icon(frame : int) -> AtlasTexture:
	var width : int = ICON_WIDTH
	if(WIDE_FRAMES.has(frame)):
		width = SLOT_WIDTH

	@warning_ignore("integer_division")
	var margin : int = (SLOT_WIDTH - width) / 2

	var icon : AtlasTexture = AtlasTexture.new()
	icon.atlas = sprite_2d.texture
	icon.region = Rect2(frame * SLOT_WIDTH + margin, 0, width, ICON_HEIGHT)
	return icon


# Returns "xbox", "playstation" or "nintendo" for a controller, without changing anything
func type_from_device(device_id : int) -> String:
	var n : String = Input.get_joy_name(device_id).to_lower()

	if("playstation" in n || "ps4" in n || "ps5" in n || "dualsense" in n || "dualshock" in n):
		return "playstation"
	elif("nintendo" in n || "switch" in n || "gamecube" in n):
		return "nintendo"

	return "xbox"
