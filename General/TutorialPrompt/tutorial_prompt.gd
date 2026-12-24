@tool
@icon("res://Assets/icons/tutorial_prompt.svg")
class_name TutorialPrompt extends Area2D
# Shows a text and the buttons to press above the player while they stand in it,
# like "Dash -> [SHIFT]". The drawing itself happens in input_hints.gd
#
# The icons come from the Actions list, or from your own PNG in Icon Sheet


#region / constant variables
# Icons taller than this are shrunk to it, so big art still fits above the player
const MAX_ICON_HEIGHT : float = 16.0

# Only for the preview in the editor. The game draws everything twice as big too,
# because of the scale of InputHints in player.tscn
const PREVIEW_SCALE : float = 2.0
const PREVIEW_SPACING : float = 5.0
const PREVIEW_ICON_SPACING : float = 2.0
const PREVIEW_ARROW : Texture2D = preload("res://Assets/icons/input_icons_tutorial.png")
const PREVIEW_ARROW_REGION : Rect2 = Rect2(1023, 0, 13, 13)
#endregion


#region / export variables
@export var text : String = "Dash" :
	set(value):
		text = value
		queue_redraw()

# One icon is shown for each entry, so "left" and "right" together can teach walking.
# A new action needs an entry in this list and in HINT_MAP in input_hints.gd
@export_enum("interact", "attack", "jump", "dash", "rewind", "heal", "left", "right", "up", "down", "pause",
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

# How many icons the PNG has from left to right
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

@export_group("Look")
# Font size of the text
@export_range(4, 64, 1, "or_greater", "suffix:px") var text_size : int = 16 :
	set(value):
		text_size = maxi(value, 1)
		queue_redraw()

@export_range(0.25, 4.0, 0.05) var arrow_scale : float = 1.0 :
	set(value):
		arrow_scale = value
		queue_redraw()

@export_range(0.25, 4.0, 0.05) var icon_scale : float = 1.0 :
	set(value):
		icon_scale = value
		queue_redraw()

# Moves only the icons. Negative x = left, negative y = up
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
	var hidden : bool = false

	if(property.name == "actions"):
		hidden = icon_sheet != null
	elif(property.name in ["horizontal_frames", "vertical_frames", "frames"]):
		hidden = icon_sheet == null

	# Still saved, so nothing is lost when the PNG is removed again
	if(hidden):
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


# Cuts the chosen icons out of the PNG. Also used by input_hints.gd
func get_sheet_icons() -> Array[AtlasTexture]:
	var icons : Array[AtlasTexture] = []
	if(icon_sheet == null):
		return icons

	var frame_size : Vector2 = icon_sheet.get_size() / Vector2(horizontal_frames, vertical_frames)
	frame_size = frame_size.floor()

	var image : Image = icon_sheet.get_image()
	if(image.is_compressed()):
		image.decompress()

	for frame in frames:
		# Skip numbers that aren't in the PNG
		if(frame < 0 || frame >= horizontal_frames * vertical_frames):
			continue

		var column : int = frame % horizontal_frames
		@warning_ignore("integer_division")
		var row : int = frame / horizontal_frames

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


# How big an icon is drawn, before Icon Scale. Also used by input_hints.gd
func get_icon_size(icon : AtlasTexture) -> Vector2:
	var icon_size : Vector2 = icon.region.size
	if(icon_size.y > MAX_ICON_HEIGHT):
		icon_size *= MAX_ICON_HEIGHT / icon_size.y

	return icon_size


# Outline and preview in the editor. Players never see them
func _draw() -> void:
	if(!Engine.is_editor_hint()):
		return

	var color : Color = Color(1, 0.85, 0.3)
	var box : Rect2 = Rect2(-size / 2, size)
	draw_rect(box, color, false, 3)

	var font : Font = ThemeDB.fallback_font
	var arrow_size : Vector2 = PREVIEW_ARROW_REGION.size * arrow_scale
	var pos : Vector2 = box.position / PREVIEW_SCALE + Vector2(0, -12)

	# From here on everything is drawn at the size it has in the game.
	# pos is the middle of the row, and moves right after each part
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * PREVIEW_SCALE)

	if(text != ""):
		var baseline : float = (font.get_ascent(text_size) - font.get_descent(text_size)) / 2
		draw_string(font, pos + Vector2(0, baseline), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, color)
		pos.x += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x + PREVIEW_SPACING

		draw_texture_rect_region(PREVIEW_ARROW,
			Rect2(pos - Vector2(0, arrow_size.y / 2), arrow_size), PREVIEW_ARROW_REGION)
		pos.x += arrow_size.x + PREVIEW_SPACING

	pos += icon_offset

	if(icon_sheet == null):
		# These icons depend on the controller, so only show their names
		draw_string(font, pos + Vector2(0, 5), ", ".join(actions),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)
		return

	for icon in get_sheet_icons():
		var icon_size : Vector2 = get_icon_size(icon) * icon_scale
		draw_texture_rect(icon, Rect2(pos - Vector2(0, icon_size.y / 2), icon_size), false)
		pos.x += icon_size.x + PREVIEW_ICON_SPACING
