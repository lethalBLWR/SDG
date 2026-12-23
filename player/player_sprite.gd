class_name PlayerSprite extends Sprite2D

# Dash trail colors, from newest to oldest
const GOLD := Color("#D6B872")
const BRONZE := Color("#855938")
const MAROON_FADED := Color("#59292B00") # The last 00 makes it invisible

var tween : Tween 


# Flashes the player gold, then fades back to normal
func tween_color(duration : float = 0.25, color : Color = GOLD) -> void: 
	if(tween):
		tween.kill()
	self_modulate = color
	tween = create_tween()
	tween.tween_property(self, "self_modulate", Color.WHITE, duration)


# Leaves a copy of the sprite behind that ages from gold to bronze to maroon.
# The oldest copies are the furthest back, so together they form the trail
func ghost() -> void:
	var p : Node2D = get_parent()
	var effect : Node2D = Node2D.new()
	
	p.add_sibling(effect)
	# Placed before the player in the tree, so it draws behind them
	effect.get_parent().move_child(effect, p.get_index())
	effect.z_index = p.z_index
	effect.global_position = p.global_position
	effect.modulate = GOLD
	
	var sprite_copy : Sprite2D = duplicate()
	# Don't copy the flash from tween_color()
	sprite_copy.self_modulate = Color.WHITE
	effect.add_child(sprite_copy)
	
	# modulate also colors the children (self_modulate wouldn't).
	# The steps run one after another
	var t : Tween = effect.create_tween()
	t.tween_property(effect, "modulate", BRONZE, 0.15)
	t.tween_property(effect, "modulate", MAROON_FADED, 0.25)
	t.tween_callback(effect.queue_free)
