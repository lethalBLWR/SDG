@tool
@icon("res://Assets/icons/enemy.svg")
class_name EnemyGroup extends Node2D
# A room that has to be cleared. Its doors open once every enemy in it is defeated, and
# after that the enemies never come back.
#
# How to use it: add enemy_group.tscn to a level and give it these children:
#  - Enemies, placed anywhere in the level. Cannons work too
#  - Door nodes, which open at the end. They don't need a Switch


signal cleared


#region / constant variables
const FADE_TIME : float = 0.6
#endregion


#region / export variables
# Clearing the room turns on a light of the ThreeWayDoor
@export_enum("none", "reflect", "dash", "jump", "boss") var finishes_challenge : String = "none"
#endregion


#region / standard variables
var enemies_left : int = 0
var pits : Array[OutOfBounds] = []
#endregion


#region / on-ready variables
@onready var status_label: Label = %StatusLabel
#endregion


func _ready() -> void:
	set_physics_process(false)
	if(Engine.is_editor_hint()):
		return

	if(SaveManager.persistent_data.get(SaveManager.get_save_id(self), "") == "cleared"):
		skip()
		return

	for c in get_children():
		if(c is Enemy):
			enemies_left += 1
			c.was_killed.connect(_on_enemy_killed)
		elif(c is Cannon && c.health > 0):
			# 0 health = can't be destroyed, so waiting for it would lock the room forever.
			# The same goes for one that was destroyed on an earlier visit
			if(c.was_destroyed_before()):
				continue

			enemies_left += 1
			c.destroyed.connect(_on_enemy_killed)

	if(enemies_left == 0):
		push_warning("EnemyGroup needs at least one enemy")
		return

	for c in owner.find_children("*", "OutOfBounds"):
		pits.append(c)

	set_physics_process(true)
	update_status()


# The room was beaten on an earlier visit
func skip() -> void:
	status_label.text = ""

	for c in get_children():
		if(c is Door):
			c.open_at_once()
		elif(c is Enemy || c is Cannon):
			c.queue_free()


func _physics_process(_delta : float) -> void:
	for c in get_children():
		if(c is Enemy && c.blackboard.health > 0 && is_in_pit(c)):
			c.burn_up()


func is_in_pit(enemy : Enemy) -> bool:
	for pit in pits:
		if(pit.has_caught(enemy)):
			return true

	return false


func _on_enemy_killed() -> void:
	enemies_left -= 1
	update_status()

	if(enemies_left <= 0):
		clear()


func clear() -> void:
	set_physics_process(false)

	# Kept in the save file the next time the player uses a save point
	SaveManager.persistent_data[SaveManager.get_save_id(self)] = "cleared"

	for c in get_children():
		if(c is Door):
			c.open()

	if(finishes_challenge != "none"):
		SaveManager.finish_challenge(finishes_challenge)

	cleared.emit()


func update_status() -> void:
	if(enemies_left > 0):
		status_label.text = "%d left" % enemies_left
		return

	status_label.text = "Room Cleared!"

	var tween : Tween = create_tween()
	tween.tween_interval(FADE_TIME * 2.0)
	tween.tween_property(status_label, "modulate:a", 0.0, FADE_TIME)
