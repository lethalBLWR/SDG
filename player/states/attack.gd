class_name PlayerStateAttack extends PlayerState


const AUDIO_ATTACK = preload("res://audio/ui_audio/attack.wav")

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
	
	if(_event.is_action_pressed("attack")):
		timer = combo_time_window
	
	if _event.is_action_pressed("jump"):
		return jump
	
	
	
	return next_state
	
#what happens each process tick of this state?
func process(delta: float) -> PlayerState:
	timer -= delta
	return next_state
	
	
#what happens each physics_process tick of this state?
func physics_process(_delta: float) -> PlayerState:
	player.velocity.x = player.direction.x * speed
	
	return null


func do_attack() -> void: 
	var anim_name : String = "attack"
	if(combo > 0): 
		anim_name = "attack_2"
	player.animation_player.play(anim_name)
	
	#Activate attack area + activate audio
	player.attack_area.activate()
	Audio.play_spatial_sound(AUDIO_ATTACK, player.global_position)
	pass


func _end_attack() -> void: 
	if(timer > 0):
		combo = wrapi(combo + 1, 0, 2)
		do_attack()
	else: 	
		next_state = idle

func _on_animation_finished(_anim_name : String) -> void:
	_end_attack()
	pass
