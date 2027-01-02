class_name RushRun extends RefCounted
# Keeps track of one run through the enemy rush: how long every room took, and the whole run.
# Everything is static, because a run goes through several levels.
# Only the fights count. Walking to the next room, or waiting at a start marker, is free
# The fastest times are kept by the SaveManager, next to the one of the tutorial


#region / constant variables
# In the order the player goes through them. Starting the first one starts a new run
const ROOMS : Array[String] = ["easy", "medium", "hard"]

# The name of the whole run in SaveManager.best_rush_times
const WHOLE_RUN : String = "run"

# Saved with the abilities from before the rush, while the player is inside (see rush_visit.gd)
const VISIT_KEY : String = "abilities_before_rush"
#endregion


#region / standard variables
# The time of each room in this run, in seconds
static var room_times : Dictionary[String, float] = {}
#endregion


static func start_room(room : String) -> void:
	# Also forget the rooms after this one, so times from an older run can't be mixed in
	for i in range(ROOMS.find(room), ROOMS.size()):
		room_times.erase(ROOMS[i])

	room_times[room] = 0.0


static func add_time(room : String, delta : float) -> void:
	room_times[room] += delta


static func get_room_time(room : String) -> float:
	return room_times.get(room, 0.0)


static func get_run_time() -> float:
	var total : float = 0.0
	for room in room_times:
		total += room_times[room]

	return total


# False if the player skipped a room, like when a room is run on its own with F6
static func is_run_finished() -> bool:
	return room_times.size() == ROOMS.size()


static func is_last_room(room : String) -> bool:
	return room == ROOMS.back()


# The player is in the rush, so the timer of the tutorial waits
static func is_visiting() -> bool:
	return SaveManager.persistent_data.has(VISIT_KEY)
