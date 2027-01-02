class_name RushRecords extends Label
# Shows the fastest times of the enemy rush on the wall


func _ready() -> void:
	var run_text : String = get_record_text(RushRun.WHOLE_RUN)
	text = "Fastest Run  " + run_text + "\n"

	for room in RushRun.ROOMS:
		text += "%s  %s      " % [room.capitalize(), get_record_text(room)]

	text = text.strip_edges()


func get_record_text(record : String) -> String:
	if(!SaveManager.best_rush_times.has(record)):
		return "--:--"

	return SaveManager.get_time_text(SaveManager.best_rush_times[record])
