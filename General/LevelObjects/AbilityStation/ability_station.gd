class_name AbilityStation extends Area2D
# An ability icon that the player can turn on and off by standing under it and pressing the
# interact button. Green = the player has the ability, grey = they don't


#region / constant variables
const ON_COLOR : Color = Color(0.35, 1.0, 0.4)
const OFF_COLOR : Color = Color(0.4, 0.42, 0.48)
const FADE_TIME : float = 0.15

# abilities_v2.png has one ability in each row, and this many pictures of it
const FRAMES_PER_ABILITY : int = 5
const FRAMES_PER_SECOND : float = 5.0

# Which row an ability is in, counting from the top
const ROWS : Dictionary = {
	"dash" : 0,
	"double_jump" : 1,
	"wall_jump" : 2,
	"rewind" : 3,
	"weapon_swap" : 5,
}

# The player knows these by another name than the code does
const NAMES : Dictionary = {
	"dash" : "Dash",
	"double_jump" : "Double Jump",
	"wall_jump" : "Wall Jump",
	"rewind" : "Reflect",
	"weapon_swap" : "Weapon Swap",
}
#endregion


#region / export variables
@export_enum("dash", "rewind", "wall_jump", "double_jump", "weapon_swap") var ability : String = "dash"
#endregion


#region / standard variables
var is_on : bool = false
var frame_time : float = 0.0
var color_tween : Tween
#endregion


#region / on-ready variables
@onready var colored: Node2D = %Colored
@onready var icon: Sprite2D = %Icon
@onready var name_label: Label = %NameLabel
#endregion


func _ready() -> void:
	name_label.text = NAMES[ability]
	icon.frame = ROWS[ability] * FRAMES_PER_ABILITY
	colored.modulate = OFF_COLOR

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


# Looks at the player instead of only reacting to the button, so the icon is also right
# after a save is loaded or the test tools are used
func _process(delta : float) -> void:
	var player : Player = get_tree().get_first_node_in_group("Player")
	if(player == null):
		return

	if(is_on != player.get(ability)):
		is_on = player.get(ability)
		update_color()

	# The icon only moves while the ability is on
	if(is_on):
		frame_time += delta
	else:
		frame_time = 0.0

	var picture : int = int(frame_time * FRAMES_PER_SECOND) % FRAMES_PER_ABILITY
	icon.frame = ROWS[ability] * FRAMES_PER_ABILITY + picture


func update_color() -> void:
	var new_color : Color = OFF_COLOR
	if(is_on):
		new_color = ON_COLOR

	if(color_tween):
		color_tween.kill()

	color_tween = create_tween()
	color_tween.tween_property(colored, "modulate", new_color, FADE_TIME)


func _on_body_entered(body : Node2D) -> void:
	if(body is not Player):
		return

	# Deferred, because a fast dash can leave one station and enter the next in the same
	# frame. Then the old one would hide this hint again
	Messages.input_hint_changed.emit.call_deferred("interact")

	if(!Messages.player_interacted.is_connected(_on_player_interacted)):
		Messages.player_interacted.connect(_on_player_interacted)


func _on_body_exited(body : Node2D) -> void:
	if(body is Player):
		stop_listening()


# The player survives scene changes, so take the hint down with the level
func _exit_tree() -> void:
	stop_listening()


func stop_listening() -> void:
	if(Messages.player_interacted.is_connected(_on_player_interacted)):
		Messages.player_interacted.disconnect(_on_player_interacted)
		Messages.input_hint_changed.emit("")


func _on_player_interacted(player : Player) -> void:
	player.choose_ability(ability, !player.get(ability))

	if(player.get(ability)):
		Audio.ui_success()
	else:
		Audio.ui_cancel()
