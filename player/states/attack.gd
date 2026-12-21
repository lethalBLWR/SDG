class_name PlayerStateAttack extends PlayerState


const ATTACK = preload("res://audio/ui_audio/attack.wav")

@export var combo_time_window : float = 0.2
@export var speed : float = 150

var timer : float = 0
var combo : int = 0

@onready var attack_sprite_2d: Sprite2D = %AttackSprite2D



#what happens when the state is initialized?
func init() -> void:
	attack_sprite_2d.visible = false 
	pass
	
#what happens when we enter this state?
func enter() -> void:
	#Play animation
	do_attack()
	player.animation_player.animation_finished.connect(_on_animation_finished)




#what happens when we exit this state?
func exit() -> void:
	timer = 0 
	combo = 0
	player.animation_player.animation_finished.disconnect(_on_animation_finished)
	next_state = null
	attack_sprite_2d.visible = false
	pass
	
#what happens when an input is pressed?
func handle_input(_event : InputEvent) -> PlayerState:
	if _event.is_action_pressed("jump"):
		return jump
	
	return next_state
	
#what happens each process tick of this state?
func process(_delta: float) -> PlayerState:
	return next_state
	
	
#what happens each physics_process tick of this state?
func physics_process(_delta: float) -> PlayerState:
	
	return null


func do_attack() -> void: 
	player.animation_player.play("attack")
	pass


func _end_attack() -> void: 
	next_state = idle

func _on_animation_finished(_anim_name : String) -> void:
	_end_attack()
	pass
