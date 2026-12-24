class_name DealOffer
extends Question
## The stranger's offer, while the game stands still.

signal accepted(deal: Deal)
signal declined

const ICON := 144.0
const GIFT := Color("9fe08a")
const PRICE := Color("ff7a6a")


func begin(deal: Deal, look: StringName) -> void:
	_clear()
	_add_picture("visitors/" + look, Vector2(128.0, 168.0))
	_add_line("Shall we make a deal?", 48, Color.WHITE)
	_add_picture(deal.icon, Vector2.ONE * ICON)
	_add_line(deal.gift, 50, GIFT)
	_add_line("but", 32, Color("c8d3e0"))
	_add_line(deal.price, 50, PRICE)
	_add_line("Both for the rest of the night", 30, Color("c8d3e0"))
	_add_button("Deal!", 56, true, func() -> void: accepted.emit(deal))
	_add_button("No thanks", 40, false, declined.emit)
	_open()


func _add_picture(path: String, room: Vector2) -> void:
	var picture := ShopScreen.make_picture(path, room)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_list.add_child(picture)
