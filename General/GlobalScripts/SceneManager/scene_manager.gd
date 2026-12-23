extends CanvasLayer
# Returns a signal to the program that a new scene was loaded into
signal load_scene_started
# Loads in the singal that the player has entered and returns where the player came from and
# the positioning that the player needs to be at for the next scene
signal new_scene_ready(target_name : String, player_offset : Vector2)
signal load_scene_finished
signal scene_entered(uid : String)


#region / standard variables
var current_scene_uid : String
var is_transitioning : bool = false     # NEW
#endregion


#region / on-ready variables
@onready var fade_animation: Control = $FadeAnimation
#endregion


func _ready() -> void:
	fade_animation.visible = false
	await get_tree().process_frame
	var current_scene : String = get_tree().current_scene.scene_file_path

	current_scene_uid = ResourceUID.path_to_uid(current_scene)
	scene_entered.emit(current_scene_uid)
	load_scene_finished.emit()
	pass


func transition_scene(new_scene : String, target_area : String,
	player_offest : Vector2, direction : String) -> bool:
	# Returns true if the scene changed, false if it didn't
	if(is_transitioning):
		return false

	is_transitioning = true
	get_tree().paused = true

	var fade_position : Vector2 = get_fade_pos(direction)
	fade_animation.visible = true

	load_scene_started.emit()
	await fade_screen(fade_position, Vector2.ZERO)

	var err := get_tree().change_scene_to_file(new_scene)
	if(err != OK):
		push_error("Scene change failed for scene: '%s'" % new_scene)
		await fade_screen(Vector2.ZERO, -fade_position)
		get_tree().paused = false
		is_transitioning = false        # NEW: must reset before this early return
		return false

	current_scene_uid = ResourceUID.path_to_uid(new_scene)
	scene_entered.emit(current_scene_uid)
	await get_tree().scene_changed

	new_scene_ready.emit(target_area, player_offest)

	await get_tree().process_frame
	await fade_screen(Vector2.ZERO, -fade_position)

	load_scene_finished.emit()
	get_tree().paused = false
	is_transitioning = false
	return true


func fade_screen(previous_position : Vector2, next_position : Vector2) -> Signal:
	fade_animation.position = previous_position

	# Creating a tween varaible in order to deal with the fade animation, tween variables are
	# a alternative to the animation player and can be used in order to make animations for things
	# where the final value of the thing you are animating isn't known
	var fade_duration : float = 0.2
	var tween : Tween = create_tween()
	tween.tween_property(fade_animation, "position", next_position, fade_duration)

	return tween.finished


func get_fade_pos(direction : String) -> Vector2:
	var viewport_width := 1920
	var viewport_height := 1080
	var position : Vector2 = Vector2(viewport_width * 2, viewport_height * 2)

	match direction:
		"left":
			position *= Vector2(-1,0)

	match direction:
		"right":
			position *= Vector2(1,0)

	match direction:
		"up":
			position *= Vector2(0,-1)

	match direction:
		"down":
			position *= Vector2(0,1)

	return position
