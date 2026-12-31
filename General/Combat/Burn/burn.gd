class_name Burn extends Node2D
# Sets the player on fire: a few small hits over time while they flicker, then it fades.
# The player makes one of these for itself. Attacks start it, see "Burn" in attack_area.gd


#region / constant variables
const FIRE = preload("res://General/LevelObjects/Fire/fire.tscn")

# Seconds between two burn hits
const HIT_DELAY : float = 0.5

# How long the flames take to shrink away after the last hit
const FADE_TIME : float = 0.4

# The player flickers between these two colors, and flashes the third on a hit
const WARM_COLOR : Color = Color(1.0, 0.8, 0.65)
const HOT_COLOR : Color = Color(1.0, 0.5, 0.3)
const HIT_COLOR : Color = Color(1.8, 0.9, 0.5)
const FLICKER_SPEED : float = 22.0

# Where the flames sit. The player's position is at their feet
const FLAME_SPOTS : Array[Vector2] = [Vector2(-18, -30), Vector2(16, -52), Vector2(-6, -84)]
const FLAME_SCALE : float = 1.3
#endregion


#region / standard variables
var player : Player
var hits_left : int = 0
var hit_damage : float = 0.0
var hit_timer : float = 0.0
var time : float = 0.0

# 1 right after a burn hit, then quickly back to 0
var flash : float = 0.0
var is_burning : bool = false
var fade_tween : Tween
#endregion


func _ready() -> void:
	player = get_parent()
	visible = false

	for spot in FLAME_SPOTS:
		var flame : AnimatedSprite2D = FIRE.instantiate()
		add_child(flame)
		flame.position = spot
		flame.scale = Vector2.ONE * FLAME_SCALE

		# Different frames, so the flames don't all move the same way
		flame.frame = randi_range(0, 4)


# Getting hit again while burning starts it over instead of adding up
func start(damage : float, hits : int) -> void:
	hit_damage = damage
	hits_left = hits
	hit_timer = HIT_DELAY
	is_burning = true

	if(fade_tween):
		fade_tween.kill()

	scale = Vector2.ONE
	modulate.a = 1.0
	visible = true


# Puts the fire out right away, like after loading a save
func stop() -> void:
	hits_left = 0
	is_burning = false
	flash = 0.0

	if(fade_tween):
		fade_tween.kill()

	visible = false
	player.sprite.modulate = Color.WHITE


func _physics_process(delta : float) -> void:
	if(!is_burning):
		return

	if(player.hp <= 0):
		stop()
		return

	flicker(delta)

	hit_timer -= delta
	if(hit_timer > 0):
		return

	hit_timer = HIT_DELAY
	hits_left -= 1
	flash = 1.0

	# Straight from the hp, so a burn doesn't knock the player back or stop their moves
	player.hp -= hit_damage

	if(hits_left <= 0):
		fade_out()


func flicker(delta : float) -> void:
	time += delta
	flash = move_toward(flash, 0.0, delta * 5.0)

	var strength : float = (sin(time * FLICKER_SPEED) + 1.0) / 2.0
	var color : Color = WARM_COLOR.lerp(HOT_COLOR, strength)

	# modulate and not self_modulate, because the dash already uses that one
	player.sprite.modulate = color.lerp(HIT_COLOR, flash)


func fade_out() -> void:
	is_burning = false

	fade_tween = create_tween().set_parallel()
	fade_tween.tween_property(self, "modulate:a", 0.0, FADE_TIME)
	fade_tween.tween_property(player.sprite, "modulate", Color.WHITE, FADE_TIME)
	fade_tween.chain().tween_callback(hide)
