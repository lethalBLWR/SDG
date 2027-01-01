@tool
@icon("res://Assets/icons/switch.svg")
class_name Switch extends Node2D

signal activated

enum Trigger {
	INTERACT,        # the player stands on it and presses the interact button
	REFLECTED_SHOT,  # a projectile that the player reflected hits it
	CANNONS_DEFEATED,  # every cannon in the level is destroyed. Invisible in the game
	ABILITY,         # the player comes in with Needed Ability. Invisible in the game
}


#region / constant variables
const DOOR_SWITCH_AUDIO = preload("uid://g588udh57jly")
#endregion


#region / export variables
@export var trigger : Trigger = Trigger.INTERACT

# Interact and Ability only: the player needs this ability before the switch works
@export_enum("none", "dash", "rewind", "wall_jump", "double_jump") var needed_ability : String = "none"

# The last switch of a challenge. Turns on one of the lights of the ThreeWayDoor
@export_enum("none", "reflect", "dash", "jump") var finishes_challenge : String = "none"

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

# Cannons Defeated only: how many are still standing
var cannons_left : int = 0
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

		# The room was already beaten, so its cannons don't come back
		if(trigger == Trigger.CANNONS_DEFEATED):
			for cannon in get_cannons():
				cannon.queue_free()
	elif(trigger == Trigger.CANNONS_DEFEATED):
		switch_node.visible = false
		watch_cannons()
	elif(trigger == Trigger.ABILITY):
		switch_node.visible = false

		# The player doesn't have the abilities from the save before this
		SceneManager.load_scene_finished.connect(_check_ability)
	elif(trigger == Trigger.REFLECTED_SHOT):
		# Look for Rewindable objects too, projectiles are on that layer
		area_2d.set_collision_mask_value(Rewindable.REWINDABLE_LAYER, true)
		area_2d.area_entered.connect(_on_shot_entered)
	else:
		area_2d.body_entered.connect(_on_player_entered)
		area_2d.body_exited.connect(_on_player_exited)


func _check_ability() -> void:
	var player : Player = get_tree().get_first_node_in_group("Player")
	if(player && player.get(needed_ability)):
		activate()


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


func _on_player_interacted(player : Player) -> void:
	if(needed_ability != "none" && !player.get(needed_ability)):
		Audio.ui_error()
		return

	activate()


# Shots that weren't reflected fly past, so a cannon can't open it by itself
func _on_shot_entered(area : Area2D) -> void:
	if(area is not RewindableProjectile || !area.is_rewound):
		return

	area.queue_free()
	activate()


# Every cannon in this level that can be destroyed, also the ones on moving platforms
func get_cannons() -> Array[Cannon]:
	var cannons : Array[Cannon] = []

	for c in owner.find_children("*", "Cannon", true, false):
		# 0 health = can't be destroyed, so waiting for it would lock the room forever
		if(c.health > 0):
			cannons.append(c)

	return cannons


func watch_cannons() -> void:
	var cannons : Array[Cannon] = get_cannons()
	if(cannons.is_empty()):
		push_warning("Switch waits for cannons, but this level has none that can be destroyed")
		return

	for cannon in cannons:
		# Destroyed on an earlier visit, so waiting for it would lock the room forever
		if(cannon.was_destroyed_before()):
			continue

		cannons_left += 1
		cannon.destroyed.connect(_on_cannon_destroyed)

	# Every cannon is already gone. Deferred, so the door is ready to hear the signal
	if(cannons_left == 0):
		activate.call_deferred()


func _on_cannon_destroyed() -> void:
	cannons_left -= 1
	if(cannons_left <= 0):
		activate()


func activate() -> void:
	# Two shots can hit in the same frame
	if(is_open):
		return

	Audio.play_spatial_sound(DOOR_SWITCH_AUDIO, global_position)
	SaveManager.persistent_data[unique_name()] = "open"

	if(finishes_challenge != "none"):
		SaveManager.finish_challenge(finishes_challenge)

	# Open first, so anything listening to the signal already sees is_open as true
	set_open()
	activated.emit()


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

	# Start from the normal way up, so flipping twice can't undo it
	switch_node.scale = switch_node.scale.abs()

	if(flip_horizontal):
		switch_node.scale.x *= -1

	if(flip_vertical):
		switch_node.scale.y *= -1


# Builds an ID like "uid://abc123/Doors/Door/Switch" from the level and where this
# switch sits in it, so its open/closed state can be saved.
# Renaming or re-parenting a switch gives it a new ID
func unique_name() -> String:
	return ResourceUID.path_to_uid(owner.scene_file_path) + "/" + str(owner.get_path_to(self))
