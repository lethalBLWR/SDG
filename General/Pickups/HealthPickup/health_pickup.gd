class_name HealthPickup extends Droppable


#region / export variables
@export var heal_amount : float = 10
#endregion


func collect(player : Player) -> void:
	player.hp += heal_amount
