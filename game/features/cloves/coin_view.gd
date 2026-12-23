class_name CoinView
extends CloveView
## Draws the coins on the ground. They hop out and fly to the hero just like cloves.

const COIN := preload("res://assets/art/chests/coin.png")


func _load_pictures() -> Dictionary:
	return {&"coin": COIN}


func _picture(_worth: int) -> StringName:
	return &"coin"
