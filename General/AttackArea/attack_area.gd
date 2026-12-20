
@icon("res://Assets/icons/attack_area.svg")
class_name AttackArea extends Area2D

@export var damage : float = 1
var _attack_id : int = 0


func _ready() -> void:
	
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_body_entered)
	
	visible = false
	monitorable = false 
	monitoring = false
	pass
	

func _on_body_entered(body : Node2D) -> void:
	if(body is DamageArea): 
		body.take_damage(self)
		pass

func activate(duration : float = 0.1) -> void:
	_attack_id += 1
	set_active()
	get_tree().create_timer(duration).timeout.connect(_end_attack.bind(_attack_id))


func _end_attack(id : int) -> void:
	if (id == _attack_id):
		set_active(false)
	
func set_active(value : bool = true) -> void: 
	monitoring = value
	visible = value
	pass
	
	
func flip(direction_x : float) -> void:
	if(direction_x > 0):
		scale.x = 1
	elif(direction_x < 0):
		scale.x = -1 
