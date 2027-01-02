class_name LoadoutMenu extends CanvasLayer
# The menu of a save point, for choosing weapons and attaching runes. This script only
# switches between the two pages, see weapons_page.gd and runes_page.gd for what is on them


signal closed


#region / on-ready variables
@onready var weapons_button: Button = %WeaponsButton
@onready var runes_button: Button = %RunesButton
@onready var close_button: Button = %CloseButton

@onready var weapons_page: WeaponsPage = %WeaponsPage
@onready var runes_page: RunesPage = %RunesPage
#endregion


func _ready() -> void:
	get_tree().paused = true

	weapons_button.pressed.connect(show_weapons)
	runes_button.pressed.connect(show_runes)
	close_button.pressed.connect(close)

	var player : Player = get_tree().get_first_node_in_group("Player")
	weapons_page.set_up(player)
	runes_page.set_up(player)

	# Tells the player there is something to look at
	var new_runes : int = player.runes.get_new_count()
	if(new_runes > 0):
		runes_button.text = "Runes (%d new)" % new_runes

	# After the pages are filled, so their buttons get the sounds too
	Audio.setup_button_audio(self)
	show_weapons()


func _unhandled_input(event : InputEvent) -> void:
	if(event.is_action_pressed("pause") || event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func show_weapons() -> void:
	weapons_page.visible = true
	runes_page.visible = false
	weapons_button.button_pressed = true

	# Controllers need a selected button to start from
	weapons_button.grab_focus()


func show_runes() -> void:
	weapons_page.visible = false
	runes_page.visible = true
	runes_button.button_pressed = true
	runes_button.text = "Runes"
	runes_button.grab_focus()

	runes_page.reveal_new_runes()


func close() -> void:
	get_tree().paused = false
	closed.emit()
	queue_free()
