class_name PlayerSprite extends Sprite2D

var tween : Tween 

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func tween_color(duration : float = 0.5, color : Color = Color(0.0, 1.5, 0.95)) -> void: 
	if(tween):
		tween.kill()
	modulate = color
	tween = create_tween()
	tween.tween_property(self, "self_modulate", Color.WHITE, duration)
	pass
	
	
	
func ghost() -> void:
	var effect : Node2D = Node2D.new()
	var p : Node2D = get_parent()
	
	p.add_sibling(effect)
	effect.z_index = 1
	effect.global_position = p.global_position
	effect.modulate = Color(0.0, 1.5, 0.95)
	
	var sprite_copy : Sprite2D = duplicate()
	effect.add_child(sprite_copy)
	
	
	var t : Tween = create_tween()
	t.set_ease(Tween.EASE_OUT)
	t.tween_property(effect,"self_modulate", Color(1,1,1,0,), 0.2)
	t.chain().tween_callback(effect.queue_free)
	
	
	
	
	
	
	
	
