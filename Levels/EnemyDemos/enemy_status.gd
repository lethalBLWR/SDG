class_name EnemyStatus extends Label
# Floats above an enemy in the demo levels and shows what it knows about the player


#region / export variables
@export var enemy : Enemy

# How far above the enemy the text is
@export_range(0.0, 500.0, 1.0, "suffix:px") var height : float = 150.0
#endregion


#region / constant variables
const CALM_COLOR : Color = Color(0.75, 0.8, 0.85)
const HEARD_COLOR : Color = Color(1, 0.85, 0.3)
const SEEN_COLOR : Color = Color(1, 0.35, 0.3)
#endregion


func _process(_delta : float) -> void:
	# The enemy deletes itself when it dies
	if(!is_instance_valid(enemy)):
		queue_free()
		return

	if(enemy.blackboard.health <= 0):
		show_status("DEFEATED", CALM_COLOR)
	elif(enemy.blackboard.target):
		show_status("SEES YOU", SEEN_COLOR)
	elif(enemy.blackboard.is_searching):
		show_status("HEARD SOMETHING", HEARD_COLOR)
	else:
		show_status("CALM", CALM_COLOR)

	global_position = enemy.global_position + Vector2(-size.x / 2, -height)


func show_status(new_text : String, color : Color) -> void:
	text = new_text
	modulate = color
