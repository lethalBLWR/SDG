class_name InteractListener extends Node
# Lets the player use something with the interact button while they stand in an Area2D.
# It shows the button hint, and always takes it down again when they leave.
#
# How to use it, in the _ready() of the object:
#	listener = InteractListener.new()
#	listener.interacted.connect(_on_player_interacted)
#	add_child(listener)
#	listener.watch(area_2d)


signal interacted(player : Player)
signal player_entered(player : Player)

# Not sent when the level is removed, because then there is nothing left to react
signal player_exited


#region / standard variables
# The hint above the player. Empty = no hint, for objects that show their own text
var hint : String = "interact"

# True while the player can press the button
var is_listening : bool = false
#endregion


func watch(area : Area2D) -> void:
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)


# The player survives scene changes, so take the hint down with the level
func _exit_tree() -> void:
	stop()


func _on_body_entered(body : Node2D) -> void:
	if(body is not Player || is_listening):
		return

	is_listening = true
	Messages.player_interacted.connect(_on_player_interacted)

	# Deferred, because a fast dash can leave one object and enter the next in the same
	# frame. Then the old one would hide this hint again
	show_hint.call_deferred()
	player_entered.emit(body)


func _on_body_exited(body : Node2D) -> void:
	if(body is not Player):
		return

	stop()

	# Removing the level also counts as leaving
	if(is_inside_tree()):
		player_exited.emit()


func _on_player_interacted(player : Player) -> void:
	interacted.emit(player)


func show_hint() -> void:
	# The player can be gone again, because this runs at the end of the frame
	if(is_listening && hint != ""):
		Messages.input_hint_changed.emit(hint)


# Stops reacting to the button and hides the hint. Safe to call more than once
func stop() -> void:
	if(!is_listening):
		return

	is_listening = false
	Messages.player_interacted.disconnect(_on_player_interacted)

	if(hint != ""):
		Messages.input_hint_changed.emit("")
