@icon("res://Assets/icons/red_coin.svg")
class_name RedCoin extends Area2D
# A collectable coin. Drop red_coin.tscn anywhere in a level and it is counted by itself,
# there is no total to update. Collected coins are kept in the save file


#region / constant variables
const COIN_SCENE : String = "res://General/LevelObjects/RedCoin/red_coin.tscn"

# Every level in this folder (and the folders inside it) is searched for coins
const LEVELS_FOLDER : String = "res://Levels/"

# Old levels the player can't reach anymore, so their coins don't count
const ARCHIVE_FOLDER : String = "Archive/"

const COLLECT_AUDIO = preload("uid://dl8rjxir7krr6")

# How far the coin floats up and down, and how fast
const BOB_HEIGHT : float = 5.0
const BOB_SPEED : float = 2.5

const COLLECT_TIME : float = 0.35
#endregion


#region / export variables
@export var collect_particles : HitParticleSettings
#endregion


#region / standard variables
# The ID of every coin in the game. Shared by all coins, and only filled once
static var _all_ids : Array[String] = []
static var _is_counted : bool = false

var bob_time : float = 0.0
#endregion


#region / on-ready variables
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
#endregion


func _ready() -> void:
	if(SaveManager.persistent_data.get(unique_name(), "") == "collected"):
		queue_free()
		return

	body_entered.connect(_on_body_entered)


func _process(delta : float) -> void:
	bob_time += delta
	sprite.position.y = sin(bob_time * BOB_SPEED) * BOB_HEIGHT


func _on_body_entered(body : Node2D) -> void:
	if(body is not Player):
		return

	# Deferred, because the physics engine doesn't allow it in the middle of a collision
	set_deferred("monitoring", false)

	# Written to the save file the next time the player uses a save point
	SaveManager.persistent_data[unique_name()] = "collected"
	Messages.red_coins_changed.emit()

	Audio.play_spatial_sound(COLLECT_AUDIO, global_position)
	VisualEffects.hit_particles(global_position, Vector2.UP, collect_particles)

	# Spin faster while it floats away
	sprite.speed_scale = 3.0
	var tween : Tween = create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y - 60.0, COLLECT_TIME)
	tween.tween_property(self, "modulate:a", 0.0, COLLECT_TIME)
	tween.chain().tween_callback(queue_free)


# Builds an ID like "uid://abc123/RedCoins/RedCoin1" from the level and where this coin
# sits in it. Renaming or re-parenting a coin gives it a new ID
func unique_name() -> String:
	return ResourceUID.path_to_uid(owner.scene_file_path) + "/" + str(owner.get_path_to(self))


#region // Counting
static func get_total() -> int:
	return _get_all_ids().size()


static func get_collected() -> int:
	var amount : int = 0

	# Goes through the coins that exist, so a deleted coin in an old save doesn't count
	for id in _get_all_ids():
		if(SaveManager.persistent_data.get(id, "") == "collected"):
			amount += 1

	return amount


static func get_left() -> int:
	return get_total() - get_collected()


static func _get_all_ids() -> Array[String]:
	if(!_is_counted):
		_is_counted = true

		# Keeps every level in memory until the end, so things they share (like the player)
		# are only loaded once
		var levels : Array[PackedScene] = []
		_find_coins(LEVELS_FOLDER, levels)

	return _all_ids


static func _find_coins(folder : String, levels : Array[PackedScene]) -> void:
	for file in ResourceLoader.list_directory(folder):
		if(file == ARCHIVE_FOLDER):
			continue

		var path : String = folder.path_join(file)

		if(file.ends_with("/")):
			_find_coins(path, levels)
		elif(file.get_extension() == "tscn" && _uses_coins(path)):
			levels.append(load(path))
			_add_coins_in(levels.back())


# Only reads the top of the file, so levels without coins never have to be loaded
static func _uses_coins(path : String) -> bool:
	for dependency in ResourceLoader.get_dependencies(path):
		if(dependency.contains(COIN_SCENE)):
			return true

	return false


# Looks at the list of nodes in the level without creating any of them
static func _add_coins_in(level : PackedScene) -> void:
	var state : SceneState = level.get_state()

	for i in state.get_node_count():
		var instance : PackedScene = state.get_node_instance(i)
		if(instance && instance.resource_path == COIN_SCENE):
			var node_path : String = str(state.get_node_path(i)).trim_prefix("./")
			_all_ids.append(ResourceUID.path_to_uid(level.resource_path) + "/" + node_path)
#endregion
