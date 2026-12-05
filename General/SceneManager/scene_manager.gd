extends CanvasLayer
# Returns a signal to the program that a new scene was loaded into
signal load_scene_started
# Loads in the singal that the player has entered and returns where the player came from and 
# the positioning that the player needs to be at for the next scene 
signal new_scene_ready(target_name : String, player_offset : Vector2)
signal load_scene_finished

func _ready() -> void:
	await get_tree().process_frame
	load_scene_finished.emit()
	pass



func transition_scene(new_scene : String, target_area : String, 
	player_offest : Vector2, direction : String) -> void: 
	
	#Load into level, fade scene out 
	load_scene_started.emit()
	
	# Wait for transition 
	await get_tree().process_frame
	get_tree().change_scene_to_file(new_scene)
	await get_tree().scene_changed
	
	# Level is ready and load level
	new_scene_ready.emit(target_area, player_offest)
	
	# Fade new scene in
	load_scene_finished.emit()
	
	pass
