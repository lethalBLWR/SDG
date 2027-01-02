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

	var listener : InteractListener = InteractListener.new()
	listener.interacted.connect(_on_player_interacted)
	add_child(listener)
	listener.watch(self)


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


func _on_player_interacted(player : Player) -> void:
	player.choose_ability(ability, !player.get(ability))

	if(player.get(ability)):
		Audio.ui_success()
	else:
		Audio.ui_cancel()
