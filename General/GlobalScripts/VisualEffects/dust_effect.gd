class_name DustEffect extends Sprite2D

enum TYPE {JUMP, LAND, HIT}


#region / on-ready variables
@onready var animation_player: AnimationPlayer = $AnimationPlayer
#endregion


func start(type : TYPE) -> void:
	var anim_name : String = "jump"

	match type:
		TYPE.JUMP:
			position.y -= 14
		TYPE.LAND:
			anim_name = "land"
			position.y -= 14
		TYPE.HIT:
			anim_name = "hit"
			position.y -= 14
			rotation_degrees = randi_range(0,3) * 90

	# It was just put here, so don't draw it sliding in from somewhere else
	reset_physics_interpolation()
	animation_player.play(anim_name)

	await animation_player.animation_finished
	queue_free()
