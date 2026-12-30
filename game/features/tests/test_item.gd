class_name TestItem
extends RefCounted
## One button on the test screen.

var name: String
var picture: Texture2D  ## or null: only its name
var act: Callable
var badge := Callable()  ## returns a short text for its corner, such as a level
var closes: bool = false  ## what it does only begins when the night goes on
var is_golden: bool = false


func _init(called: String, shown: Texture2D, does: Callable) -> void:
	name = called
	picture = shown
	act = does


## Its look says that this is something big.
func golden() -> TestItem:
	is_golden = true
	return self


## The night goes on first, and then it happens.
func closing() -> TestItem:
	closes = true
	return self


func with_badge(from: Callable) -> TestItem:
	badge = from
	return self
