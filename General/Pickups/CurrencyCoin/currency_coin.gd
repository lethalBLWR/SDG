class_name CurrencyCoin extends Droppable
# The money that enemies drop. Not the same as RedCoin, which is counted for each level


#region / export variables
@export var value : int = 1
#endregion


func collect(player : Player) -> void:
	player.currency += value
