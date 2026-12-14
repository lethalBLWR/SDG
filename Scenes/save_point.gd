@icon("res://Assets/icons/save_point.svg")
class_name SavePoint extends Node2D
@onready var area_2d: Area2D = %Area2D
@onready var animation_player: AnimationPlayer = $Node2D/AnimationPlayer

func _ready() -> void: 
	area_2d.body_entered.connect(_on_player_entered)
	area_2d.body_exited.connect(_on_player_exited)

	
	
func _on_player_entered(node: Node2D) -> void: 
	print("Player touched save point")
	if(node is not Player):
		return
	Messages.player_interacted.connect(_on_player_interacted)
	Messages.input_hint_changed.emit("interact")
	print("B - listeners: ", Messages.player_interacted.get_connections().size())
	pass 

func _on_player_exited(node : Node2D) -> void:
	if(node is not Player):
		return
	print("Player has exited the save point")
	Messages.player_interacted.disconnect(_on_player_interacted)
	Messages.input_hint_changed.emit("")
	pass
	
	
func _on_player_interacted(player : Player) -> void: 

	print("1 - interact received")
	SaveManager.save_game()
	print("2 - game saved")
	Messages.player_healed.emit(999)
	print("3 - heal sent")
	animation_player.play("game_saved")
	animation_player.seek(0, true)
	print("4 - animation playing: ", animation_player.current_animation)
