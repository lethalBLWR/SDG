@icon("res://Assets/icons/input_hints.svg")
class_name InputHints extends Node2D


#region / constant variables
const HINT_MAP : Dictionary = {
	"keyboard" : {
		"interact" : 12,
		"attack" : 10,
		"jump" :  9,
		"dash" : 11,
		"up" : 13
	},
	"playstation" : {
		"interact" : 0,
		"attack" : 2,
		"jump" :  1,
		"dash" : 3,
		"up" : 4
	},
	"xbox" : {
		"interact" : 8,
		"attack" : 7,
		"jump" :  5,
		"dash" : 6,
		"up" : 4
	},
	"nintendo" : {
		"interact" : 7,
		"attack" : 8,
		"jump" :  6,
		"dash" : 5,
		"up" : 4
	}
}
#endregion


#region / standard variables
var controller_type : String = "keyboard"
var current_hint : String = ""
var controller_checked : bool = false
#endregion


#region / on-ready variables
@onready var sprite_2d: Sprite2D = $Sprite2D
#endregion


func _ready() -> void:
	visible = false

	Messages.input_hint_changed.connect(_on_hint_changed)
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


func refresh_hint() -> void:
	if(current_hint == ""):
		visible = false
	else:
		visible = true
		sprite_2d.frame = HINT_MAP[controller_type].get(current_hint, 0)

	pass


# Returns "xbox", "playstation" or "nintendo" for a controller, without changing anything
func type_from_device(device_id : int) -> String:
	var n : String = Input.get_joy_name(device_id).to_lower()

	if("playstation" in n || "ps4" in n || "ps5" in n || "dualsense" in n || "dualshock" in n):
		return "playstation"
	elif("nintendo" in n || "switch" in n || "gamecube" in n):
		return "nintendo"

	return "xbox"
