@tool
@icon("res://Assets/icons/switch.svg")
class_name Switch extends Node2D

const DOOR_SWITCH_AUDIO = preload("uid://g588udh57jly")

signal activated
@onready var switch_node: Sprite2D = $SwitchNode
@onready var area_2d: Area2D = $SwitchNode/Area2D
@export var flip_horizontal : bool = false :
	set(value):
		flip_horizontal = value
		_apply_flip()
@export var flip_vertical : bool = false :
	set(value):
		flip_vertical = value
		_apply_flip()	
	
	
var is_open : bool = false

	
func _ready() -> void:
	_apply_flip()

	if(SaveManager.persistent_data.get_or_add(unique_name(), "closed") == "open"):
		set_open()
		pass
	
	else:
		area_2d.body_entered.connect(_on_player_entered)
		area_2d.body_exited.connect(_on_player_exited)
		pass
		

func _on_player_entered(_n : Node2D) -> void: 
	
	Messages.input_hint_changed.emit("interact")
	Messages.player_interacted.connect(_on_player_interacted)
	pass

func _on_player_exited(_n : Node2D) -> void: 
	Messages.input_hint_changed.emit("")
	Messages.player_interacted.disconnect(_on_player_interacted)
	
	pass


func _apply_flip() -> void:
	# The setters can run while the scene is still loading, before
	# $SwitchNode exists, so wait until the node is ready
	if !is_node_ready():
		return
	switch_node.scale.x = absf(switch_node.scale.x) * (-1 if flip_horizontal else 1)
	switch_node.scale.y = absf(switch_node.scale.y) * (-1 if flip_vertical else 1)

func _on_player_interacted(_player : Player) -> void: 
	
	Audio.play_spatial_sound(DOOR_SWITCH_AUDIO, global_position)
	SaveManager.persistent_data[unique_name()] = "open"
	activated.emit()
	set_open()
	pass
	
	
	
func set_open() -> void: 
	is_open = true
	switch_node.flip_h = true
	switch_node.modulate = Color.GRAY
	switch_node.queue_free()
	pass


func unique_name() -> String:
	var u_name : String = ResourceUID.path_to_uid(owner.scene_file_path)
	u_name += "/" + get_parent().name + "/" + name
	return u_name
	
