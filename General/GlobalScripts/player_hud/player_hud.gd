extends Node


@onready var hp_margins: MarginContainer = %HpMargins
@onready var hp_bar: TextureProgressBar = %HpBar

func _ready() -> void: 
	Messages.player_health_changed.connect(update_health_bar)
	
	pass
	
	
	
func update_health_bar(hp : float, max_hp : float) -> void: 
	
	var value : float = (hp / max_hp) * 100
	print("HUD update: ", hp, "/", max_hp, " -> bar value ", value)
	hp_bar.value = value 
	hp_margins.size.x = max_hp + 22

	
