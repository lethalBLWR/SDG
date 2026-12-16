@icon("res://Assets/icons/input_hints.svg")
class_name InputHints extends Node2D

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
		"dash" : 6,
		"up" : 4
	}		
	
	
}

var controller_type : String = "keyboard"
@onready var sprite_2d: Sprite2D = $Sprite2D
func _ready() -> void: 
	visible = false 
	Messages.input_hint_changed.connect(_on_hint_changed)
	pass
	

func _input(event: InputEvent) -> void:
	if(event is InputEventMouse || event is InputEventKey): 
		controller_type = "keyboard"
	elif(event is InputEventJoypadButton):
		get_controller_type(event.device) 
	pass



func get_controller_type(device_id : int) -> void: 
	var n : String = Input.get_joy_name(device_id).to_lower()
	if ("xbox" in n || "x" in n): 
		controller_type = "xbox"
		
	if("playstation" in n || "ps" in n || "dualsense" in n):
		controller_type = "playstation" 
		
	elif("nintendo" in n || "switch" in n || "gamecube"): 
		controller_type = "nintendo"
		
	else: 
		controller_type = "xbox"
	
	print(controller_type)
	set_process_input(false)
	# Need to add in something to reenable set_process if a new controller is added that isn't the 
	# same type of the previous controller
	
	
	pass
	
	
func _on_hint_changed(hint : String) -> void: 
	if(hint == ""):
		visible = false
	else: 
		visible = true 
		sprite_2d.frame = HINT_MAP[controller_type].get(hint, "0")
	pass
