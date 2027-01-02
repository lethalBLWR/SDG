@tool
@icon("res://Assets/icons/ability_pickup.svg")
class_name GearPickup extends Area2D
# A weapon or a rune lying in a level. The player gets it by touching it, and can equip it at
# the next save point. Choose the weapon or the rune in the Inspector, not both


#region / constant variables
const TEXT_TIME : float = 1.5
const TEXT_RISE : float = 40.0
#endregion


#region / export variables
@export var weapon : WeaponData :
	set(value):
		weapon = value
		update_icon()

@export var rune : RuneData :
	set(value):
		rune = value
		update_icon()

@export var pickup_audio : AudioStream
#endregion


#region / on-ready variables
@onready var sprite: Sprite2D = %Sprite
@onready var name_label: Label = %NameLabel
#endregion


func _ready() -> void:
	update_icon()
	name_label.visible = false

	if(Engine.is_editor_hint()):
		return

	if(weapon == null && rune == null):
		push_warning("%s has no weapon or rune" % name)
		queue_free()
		return

	if(SaveManager.persistent_data.has("owned_" + get_gear_id())):
		queue_free()
		return

	body_entered.connect(_on_body_entered)


func update_icon() -> void:
	# The Inspector's values are set before the sprite exists
	if(!is_node_ready()):
		return

	sprite.texture = null
	if(weapon):
		sprite.texture = weapon.icon
	elif(rune):
		sprite.texture = rune.icon


func get_gear_id() -> String:
	if(weapon):
		return weapon.get_id()

	return rune.get_id()


func _on_body_entered(body : Node2D) -> void:
	if(body is not Player || body.hp <= 0):
		return

	# Only once, the node stays until its text is gone
	body_entered.disconnect(_on_body_entered)

	if(weapon):
		body.weapons.unlock(weapon)
		name_label.text = weapon.weapon_name
	else:
		body.runes.unlock(rune)
		name_label.text = rune.rune_name

	if(pickup_audio):
		Audio.play_spatial_sound(pickup_audio, global_position)

	show_name()


# The name floats up and fades away
func show_name() -> void:
	sprite.visible = false
	name_label.visible = true

	var tween : Tween = create_tween()
	tween.tween_property(name_label, "position:y", name_label.position.y - TEXT_RISE, TEXT_TIME)
	tween.parallel().tween_property(name_label, "modulate:a", 0.0, TEXT_TIME / 2).set_delay(TEXT_TIME / 2)
	tween.tween_callback(queue_free)
