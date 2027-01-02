class_name Glint extends Node2D
# A small star that flashes once and is gone, like light catching the tip of a blade.
# Made by VisualEffects.glint()


#region / constant variables
const GROW_TIME : float = 0.05
const FADE_TIME : float = 0.16

# How thick the star is in the middle, compared to its size. Lower = thinner points
const MIDDLE : float = 0.14

# The up and down points are shorter than the sideways ones
const HEIGHT : float = 0.7

# The bright center, compared to the whole star
const CENTER_SIZE : float = 0.45
#endregion


#region / standard variables
var color : Color = Color.WHITE

# From the middle to the end of a sideways point, in pixels
var size : float = 20.0
#endregion


func start(new_color : Color, new_size : float) -> void:
	color = new_color
	size = new_size
	queue_redraw()

	# A different angle every time, so hits in a row don't look the same
	rotation_degrees = randf_range(-15.0, 15.0)
	scale = Vector2.ZERO

	var tween : Tween = create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, GROW_TIME)
	tween.tween_property(self, "scale", Vector2(0.3, 0.3), FADE_TIME)
	tween.parallel().tween_property(self, "modulate:a", 0.0, FADE_TIME)
	tween.tween_callback(queue_free)


func _draw() -> void:
	draw_star(size, color)
	draw_star(size * CENTER_SIZE, color.lerp(Color.WHITE, 0.7))


func draw_star(length : float, star_color : Color) -> void:
	var middle : float = length * MIDDLE
	var height : float = length * HEIGHT

	draw_colored_polygon(PackedVector2Array([
		Vector2(length, 0), Vector2(middle, middle),
		Vector2(0, height), Vector2(-middle, middle),
		Vector2(-length, 0), Vector2(-middle, -middle),
		Vector2(0, -height), Vector2(middle, -middle),
	]), star_color)
