@tool
@icon("res://Assets/icons/tutorial_prompt.svg")
class_name TutorialPrompt extends Area2D
# Shows a text and the buttons to press above the player while they stand in it,
# like "Dash -> [SHIFT]". The drawing itself happens in input_hints.gd
#
# The icons come from the Actions list, or from your own PNG in Icon Sheet
# The Combo settings add more after a plus, like "Wall Jump -> [SPACE] [+] Wall"


#region / constant variables
# Icons taller than this are shrunk to it, so big art still fits above the player
const MAX_ICON_HEIGHT : float = 16.0

# The [+] between the parts of a combo
const PLUS_SHEET : Texture2D = preload("res://Assets/Sprites/UI/input_icons_tutorial.png")
const PLUS_REGION : Rect2 = Rect2(995, 1, 11, 11)

# Only for the preview in the editor. The game draws everything twice as big too,
# because of the scale of InputHints in player.tscn
const PREVIEW_SCALE : float = 2.0
const PREVIEW_COLOR : Color = Color(1, 0.85, 0.3)
const PREVIEW_SPACING : float = 5.0
const PREVIEW_ICON_SPACING : float = 2.0
const PREVIEW_ARROW : Texture2D = preload("res://Assets/Sprites/UI/input_icons_tutorial.png")
const PREVIEW_ARROW_REGION : Rect2 = Rect2(1023, 0, 13, 13)
#endregion


#region / export variables
@export var text : String = "Dash" :
	set(value):
		text = value
		queue_redraw()

# One icon is shown for each entry, so "left" and "right" together can teach walking.
# A new action needs an entry in this list and in HINT_MAP in input_hints.gd
@export_enum("interact", "attack", "jump", "dash", "rewind", "aim", "heal", "left", "right", "up", "down", "pause",
	"ui_accept", "ui_select", "ui_cancel", "ui_focus_next", "ui_left", "ui_right", "ui_up", "ui_down")
var actions : Array[String] = ["dash"] :
	set(value):
		actions = value
		queue_redraw()

@export_group("Custom Icons")
# Your own PNG. When this is set, it is used instead of the Actions list
@export var icon_sheet : Texture2D :
	set(value):
		icon_sheet = value
		notify_property_list_changed()
		queue_redraw()

# How many icons the PNG has from left to right. Not used for input_icons_tutorial.png,
# its icons are counted automatically (see get_frame_count)
@export_range(1, 100, 1, "or_greater") var horizontal_frames : int = 1 :
	set(value):
		horizontal_frames = maxi(value, 1)
		queue_redraw()

# How many icons the PNG has from top to bottom
@export_range(1, 100, 1, "or_greater") var vertical_frames : int = 1 :
	set(value):
		vertical_frames = maxi(value, 1)
		queue_redraw()

# Which icons to show. 0 is the top left one, counting right and then down
@export var frames : Array[int] = [0] :
	set(value):
		frames = value
		queue_redraw()

@export_group("Combo")
# More buttons, each with a [+] in front of it. They also work after an Icon Sheet
@export_enum("interact", "attack", "jump", "dash", "rewind", "aim", "heal", "left", "right", "up", "down", "pause",
	"ui_accept", "ui_select", "ui_cancel", "ui_focus_next", "ui_left", "ui_right", "ui_up", "ui_down")
var combo_actions : Array[String] = [] :
	set(value):
		combo_actions = value
		queue_redraw()

# The same, but used with Icon Sheet. The numbers work like the ones in Frames
@export var combo_frames : Array[int] = [] :
	set(value):
		combo_frames = value
		queue_redraw()

# Words at the end of the row, each with a [+] in front of it
@export var combo_texts : Array[String] = [] :
	set(value):
		combo_texts = value
		queue_redraw()

@export_range(0.25, 8.0, 0.05, "or_greater") var plus_scale : float = 1.0 :
	set(value):
		plus_scale = value
		queue_redraw()

# Empty space on both sides of the [+]
@export_range(0, 32, 0.5, "or_greater", "suffix:px") var plus_spacing : float = 8.0 :
	set(value):
		plus_spacing = maxf(value, 0)
		queue_redraw()

@export_group("Look")
# Font size of the text and the combo texts
@export_range(4, 64, 1, "or_greater", "suffix:px") var text_size : int = 16 :
	set(value):
		text_size = maxi(value, 1)
		queue_redraw()

@export_range(0.25, 8.0, 0.05, "or_greater") var arrow_scale : float = 1.0 :
	set(value):
		arrow_scale = value
		queue_redraw()

# Every icon at once. To change only one of them, use the two lists below
@export_range(0.25, 8.0, 0.05, "or_greater") var icon_scale : float = 1.0 :
	set(value):
		icon_scale = value
		queue_redraw()

# One size for each icon in Actions (or Frames), in the same order. 1 = normal,
# 2 = twice as big. Multiplied by Icon Scale. Icons without an entry stay normal
@export_range(0.25, 8.0, 0.05, "or_greater") var icon_sizes : Array[float] = [] :
	set(value):
		icon_sizes = _fill_new_sizes(value)
		queue_redraw()

# The same for the icons after a [+]: first Combo Frames, then Combo Actions
@export_range(0.25, 8.0, 0.05, "or_greater") var combo_icon_sizes : Array[float] = [] :
	set(value):
		combo_icon_sizes = _fill_new_sizes(value)
		queue_redraw()

# Moves the icons and the combo. Negative x = left, negative y = up
@export var icon_offset : Vector2 = Vector2.ZERO :
	set(value):
		icon_offset = value
		queue_redraw()

@export_group("")
# The node's origin is the middle of the box
@export var size : Vector2 = Vector2(256, 192) :
	set(value):
		size = value.max(Vector2(4, 4))
		_update_size()
#endregion


#region / on-ready variables
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
#endregion


func _ready() -> void:
	_update_size()
	if(Engine.is_editor_hint()):
		return

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


# The player survives scene changes, so take the prompt down with the level
func _exit_tree() -> void:
	if(!Engine.is_editor_hint()):
		Messages.tutorial_prompt_exited.emit(self)


# Only shows the settings that are being used in the Inspector
func _validate_property(property : Dictionary) -> void:
	var should_hide : bool = false

	if(property.name == "actions"):
		should_hide = icon_sheet != null
	elif(property.name in ["horizontal_frames", "vertical_frames", "frames", "combo_frames"]):
		should_hide = icon_sheet == null

	# Still saved, so nothing is lost when the PNG is removed again
	if(should_hide):
		property.usage &= ~PROPERTY_USAGE_EDITOR


func _on_body_entered(body : Node2D) -> void:
	if(body is Player):
		Messages.tutorial_prompt_entered.emit(self)


func _on_body_exited(body : Node2D) -> void:
	if(body is Player):
		Messages.tutorial_prompt_exited.emit(self)


func _update_size() -> void:
	# The setter can run while the scene is still loading, before the child exists
	if(!is_node_ready()):
		return

	# A new shape each time, so two prompts never share one
	var rect : RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	collision_shape.shape = rect
	queue_redraw()


# Cuts the icons with these numbers out of the PNG. Also used by input_hints.gd
func get_sheet_icons(icon_frames : Array[int]) -> Array[AtlasTexture]:
	var icons : Array[AtlasTexture] = []
	if(icon_sheet == null):
		return icons

	var frame_count : Vector2i = get_frame_count()
	var frame_size : Vector2 = icon_sheet.get_size() / Vector2(frame_count)
	frame_size = frame_size.floor()

	var image : Image = icon_sheet.get_image()
	if(image.is_compressed()):
		image.decompress()

	for frame in icon_frames:
		# Skip numbers that aren't in the PNG
		if(frame < 0 || frame >= frame_count.x * frame_count.y):
			continue

		var column : int = frame % frame_count.x
		@warning_ignore("integer_division")
		var row : int = frame / frame_count.x

		var icon : AtlasTexture = AtlasTexture.new()
		icon.atlas = icon_sheet
		icon.region = Rect2(Vector2(column, row) * frame_size, frame_size)

		# Cut off the empty space left and right, so it doesn't push the icon away
		var used : Rect2i = image.get_region(Rect2i(icon.region)).get_used_rect()
		if(used.size.x > 0):
			icon.region.position.x += used.position.x
			icon.region.size.x = used.size.x

		# Stops the edge of the icon next to it from showing
		icon.filter_clip = true
		icons.append(icon)

	return icons


# How many icons the PNG has from left to right (x) and top to bottom (y).
# The project's own sheet is counted by its slot width, so adding an icon at the end
# never moves the icons of prompts that already exist
func get_frame_count() -> Vector2i:
	if(icon_sheet == PLUS_SHEET):
		@warning_ignore("integer_division")
		return Vector2i(icon_sheet.get_width() / InputHints.SLOT_WIDTH, 1)

	return Vector2i(horizontal_frames, vertical_frames)


# Cuts the [+] out of its sheet. Also used by input_hints.gd
func get_plus_icon() -> AtlasTexture:
	var plus : AtlasTexture = AtlasTexture.new()
	plus.atlas = PLUS_SHEET
	plus.region = PLUS_REGION
	return plus


# Add Element makes a new entry with 0, which would hide the icon, so start it at 1
func _fill_new_sizes(sizes : Array[float]) -> Array[float]:
	var filled : Array[float] = sizes.duplicate()

	for i in filled.size():
		if(filled[i] <= 0):
			filled[i] = 1.0

	return filled


# How much bigger one icon is drawn. index = its place in the list. Also used by input_hints.gd
func get_icon_scale(index : int) -> float:
	if(index < icon_sizes.size()):
		return icon_scale * icon_sizes[index]

	return icon_scale


func get_combo_icon_scale(index : int) -> float:
	if(index < combo_icon_sizes.size()):
		return icon_scale * combo_icon_sizes[index]

	return icon_scale


# How big an icon is drawn, before the scales above. Also used by input_hints.gd
func get_icon_size(icon : AtlasTexture) -> Vector2:
	var icon_size : Vector2 = icon.region.size
	if(icon_size.y > MAX_ICON_HEIGHT):
		icon_size *= MAX_ICON_HEIGHT / icon_size.y

	return icon_size


# Outline and preview in the editor. Players never see them
func _draw() -> void:
	if(!Engine.is_editor_hint()):
		return

	var box : Rect2 = Rect2(-size / 2, size)
	draw_rect(box, PREVIEW_COLOR, false, 3)

	var arrow_size : Vector2 = PREVIEW_ARROW_REGION.size * arrow_scale
	var pos : Vector2 = box.position / PREVIEW_SCALE + Vector2(0, -12)

	# From here on everything is drawn at the size it has in the game.
	# pos is the middle of the row, and moves right after each part
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * PREVIEW_SCALE)

	if(text != ""):
		pos.x += _draw_preview_text(text, pos, text_size) + PREVIEW_SPACING

		draw_texture_rect_region(PREVIEW_ARROW,
			Rect2(pos - Vector2(0, arrow_size.y / 2), arrow_size), PREVIEW_ARROW_REGION)
		pos.x += arrow_size.x + PREVIEW_SPACING

	pos += icon_offset

	var combo_index : int = 0

	if(icon_sheet == null):
		# The game shows the buttons of the controller being used, this is the keyboard
		for i in actions.size():
			if(i > 0):
				pos.x += PREVIEW_ICON_SPACING
			pos.x += _draw_preview_action(actions[i], pos, get_icon_scale(i))
	else:
		var icons : Array[AtlasTexture] = get_sheet_icons(frames)
		for i in icons.size():
			if(i > 0):
				pos.x += PREVIEW_ICON_SPACING
			pos.x += _draw_preview_icon(icons[i], pos, get_icon_scale(i))

		for icon in get_sheet_icons(combo_frames):
			pos.x += _draw_preview_plus(pos)
			pos.x += _draw_preview_icon(icon, pos, get_combo_icon_scale(combo_index))
			combo_index += 1

	for action in combo_actions:
		pos.x += _draw_preview_plus(pos)
		pos.x += _draw_preview_action(action, pos, get_combo_icon_scale(combo_index))
		combo_index += 1

	for combo_text in combo_texts:
		pos.x += _draw_preview_plus(pos)
		pos.x += _draw_preview_text(combo_text, pos, text_size)


# These draw one part of the preview and return how wide it was
func _draw_preview_text(words : String, pos : Vector2, font_size : int) -> float:
	var font : Font = ThemeDB.fallback_font
	var baseline : float = (font.get_ascent(font_size) - font.get_descent(font_size)) / 2
	draw_string(font, pos + Vector2(0, baseline), words,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, PREVIEW_COLOR)
	return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


# The keyboard icon of an action, cut out the same way as in input_hints.gd
func _draw_preview_action(action : String, pos : Vector2, icon_size_scale : float) -> float:
	var frame : int = InputHints.HINT_MAP["keyboard"].get(action, 0)
	var width : int = InputHints.ICON_WIDTH

	if(InputHints.WIDE_FRAMES.has(frame)):
		width = InputHints.SLOT_WIDTH

	@warning_ignore("integer_division")
	var margin : int = (InputHints.SLOT_WIDTH - width) / 2
	var region : Rect2 = Rect2(frame * InputHints.SLOT_WIDTH + margin, 0, width, InputHints.ICON_HEIGHT)
	var icon_size : Vector2 = region.size * icon_size_scale

	draw_texture_rect_region(PLUS_SHEET, Rect2(pos - Vector2(0, icon_size.y / 2), icon_size), region)
	return icon_size.x


func _draw_preview_icon(icon : AtlasTexture, pos : Vector2, icon_size_scale : float) -> float:
	var icon_size : Vector2 = get_icon_size(icon) * icon_size_scale
	draw_texture_rect(icon, Rect2(pos - Vector2(0, icon_size.y / 2), icon_size), false)
	return icon_size.x


func _draw_preview_plus(pos : Vector2) -> float:
	var plus_size : Vector2 = PLUS_REGION.size * plus_scale
	draw_texture_rect_region(PLUS_SHEET,
		Rect2(pos + Vector2(plus_spacing, -plus_size.y / 2), plus_size), PLUS_REGION)
	return plus_size.x + plus_spacing * 2
