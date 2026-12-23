@tool
@icon("res://Assets/icons/switch.svg")
class_name Switch extends Node2D

signal activated


#region / constant variables
const DOOR_SWITCH_AUDIO = preload("uid://g588udh57jly")
#endregion


#region / export variables
@export var flip_horizontal : bool = false :
	set(value):
		flip_horizontal = value
		_apply_flip()

@export var flip_vertical : bool = false :
	set(value):
		flip_vertical = value
		_apply_flip()
#endregion


#region / standard variables
var is_open : bool = false
#endregion


#region / on-ready variables
@onready var switch_node: Sprite2D = $SwitchNode
@onready var area_2d: Area2D = $SwitchNode/Area2D
#endregion


func _ready() -> void:
	_apply_flip()

	# @tool scripts run in the editor too. Only the flip should happen there;
	# SaveManager and the save checks only work in the running game.
	if(Engine.is_editor_hint()):
		return

	if(SaveManager.persistent_data.get_or_add(unique_name(), "closed") == "open"):
		set_open()
	else:
		area_2d.body_entered.connect(_on_player_entered)
		area_2d.body_exited.connect(_on_player_exited)


func _on_player_entered(node : Node2D) -> void:
	if(node is not Player):
		return

	Messages.input_hint_changed.emit("interact")
	if(!Messages.player_interacted.is_connected(_on_player_interacted)):
		Messages.player_interacted.connect(_on_player_interacted)


func _on_player_exited(node : Node2D) -> void:
	if(node is not Player):
		return
	_stop_listening()


func _on_player_interacted(_player : Player) -> void:
	Audio.play_spatial_sound(DOOR_SWITCH_AUDIO, global_position)
	SaveManager.persistent_data[unique_name()] = "open"
	activated.emit()
	set_open()


func set_open() -> void:
	is_open = true

	# Stop listening right away instead of relying on body_exited
	# firing when the Area2D is deleted
	_stop_listening()
	switch_node.queue_free()


# Hides the interact hint and stops reacting to the interact button.
# Safe to call more than once.
func _stop_listening() -> void:
	if(Messages.player_interacted.is_connected(_on_player_interacted)):
		Messages.player_interacted.disconnect(_on_player_interacted)
		Messages.input_hint_changed.emit("")


func _apply_flip() -> void:
	# The setters can run while the scene is still loading, before
	# $SwitchNode exists, so wait until the node is ready
	if(!is_node_ready()):
		return

	switch_node.scale.x = absf(switch_node.scale.x) * (-1 if flip_horizontal else 1)
	switch_node.scale.y = absf(switch_node.scale.y) * (-1 if flip_vertical else 1)


# Builds an ID like "uid://abc123/Doors/Switch" that's unique to this
# switch, so its open/closed state can be saved
func unique_name() -> String:
	var u_name : String = ResourceUID.path_to_uid(owner.scene_file_path)
	u_name += "/" + get_parent().name + "/" + name
	return u_name
