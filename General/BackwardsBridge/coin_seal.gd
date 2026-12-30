class_name CoinSeal extends Area2D
# A coin carved into the floor above a hidden room. Stays dark until every red coin is
# collected. Put it in a BackwardsBridge that has Needs All Coins turned on


#region / constant variables
const DARK_COLOR : Color = Color(0.3, 0.3, 0.36, 0.85)
const FADE_TIME : float = 0.3
const LIGHT_UP_TIME : float = 0.6
#endregion


#region / standard variables
var text_tween : Tween
#endregion


#region / on-ready variables
@onready var coin: AnimatedSprite2D = $Coin
@onready var amount_label: Label = $AmountLabel
#endregion


func _ready() -> void:
	coin.stop()
	coin.frame = 0
	coin.modulate = DARK_COLOR
	amount_label.modulate.a = 0.0

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


# Spins up in full color and then disappears. Called by BackwardsBridge just before it opens
func light_up() -> void:
	set_deferred("monitoring", false)
	fade_text(0.0)
	coin.play("spin", 2.0)

	var tween : Tween = create_tween()
	tween.tween_property(coin, "modulate", Color.WHITE, LIGHT_UP_TIME)
	await tween.finished

	coin.visible = false


func fade_text(alpha : float) -> void:
	if(text_tween):
		text_tween.kill()

	text_tween = create_tween()
	text_tween.tween_property(amount_label, "modulate:a", alpha, FADE_TIME)


func _on_body_entered(body : Node2D) -> void:
	if(body is not Player):
		return

	amount_label.text = "%d/%d" % [RedCoin.get_collected(), RedCoin.get_total()]
	fade_text(1.0)


func _on_body_exited(body : Node2D) -> void:
	# Removing the level also counts as leaving
	if(body is Player && is_inside_tree()):
		fade_text(0.0)
