class_name ShopScreen
extends Question
## The merchant's shop, while the game stands still. Tap something to buy it, as often as your gold allows.
## Or the Worker's thanks: tap the one you want.

signal bought(good: Shop.Good)
signal left

const ART := "res://assets/art/"
const ROW := Vector2(640.0, 176.0)
const ICON := 96.0
const COIN := 35.0
const PORTRAIT := Vector2(128.0, 168.0)
const TOO_MUCH := Color("ff7a6a")
const SOLD := Color(1.0, 1.0, 1.0, 0.35)

var _shop: Shop
var _build: Build
var _look: StringName
var _sounds: Sounds
var _is_gift: bool = false


func _init(sounds: Sounds) -> void:
	super()
	_sounds = sounds


## look: the merchant's picture.
func begin(shop: Shop, build: Build, look: StringName, is_gift: bool = false) -> void:
	_is_gift = is_gift
	_shop = shop
	_build = build
	_look = look
	_fill()
	_open()


func _fill() -> void:
	_clear()
	var face := make_picture("visitors/" + _look, PORTRAIT)
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_list.add_child(face)
	_add_line("You saved me!" if _is_gift else "Have a look!", 52, Color.WHITE)
	if _is_gift:
		_add_line("Take one of these", 36, LevelCard.GOLD)
		for good: Shop.Good in _shop.goods:
			_list.add_child(_row(good))
		return
	var purse := _price_tag(_build.gold, LevelCard.GOLD, 48)
	purse.alignment = BoxContainer.ALIGNMENT_CENTER
	_list.add_child(purse)
	for good: Shop.Good in _shop.goods:
		_list.add_child(_row(good))
	_add_button("Leave", 48, false, left.emit)


func _row(good: Shop.Good) -> Button:
	var can_pay := _build.gold >= good.price
	var button := Button.new()
	button.custom_minimum_size = ROW
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.disabled = good.is_sold
	button.add_theme_stylebox_override("disabled", LevelCard.make_box(Color(0.1, 0.1, 0.14), Color("4a4f60")))
	if can_pay and not good.is_sold:
		for state: String in ["normal", "hover"]:
			button.add_theme_stylebox_override(state, LevelCard.make_box(Color(0.2, 0.17, 0.1), LevelCard.GOLD))
	button.pressed.connect(_tap.bind(good))
	var parts := HBoxContainer.new()
	parts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parts.add_theme_constant_override("separation", 24)
	parts.position = Vector2(24.0, 14.0)
	parts.size = ROW - Vector2(48.0, 28.0)
	button.add_child(parts)
	parts.add_child(make_picture(good.icon, Vector2.ONE * ICON))
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation", 0)
	lines.add_child(LevelCard.make_line(good.name, 34, Color.WHITE))
	lines.add_child(LevelCard.make_line(good.text, 27, Color("c8d3e0")))
	parts.add_child(lines)
	if good.is_sold:
		var word := LevelCard.make_line("Sold", 36, Color.WHITE)
		word.autowrap_mode = TextServer.AUTOWRAP_OFF
		word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		parts.add_child(word)
		parts.modulate = SOLD
	elif not _is_gift:
		parts.add_child(_price_tag(good.price, LevelCard.GOLD if can_pay else TOO_MUCH, 40))
	return button


func _tap(good: Shop.Good) -> void:
	if not visible or Time.get_ticks_msec() - _open_since < GUARD_SECONDS * 1000.0:
		return
	if not _shop.buy(good, _build):
		_sounds.play(&"block")
		return
	_sounds.play(&"choose")
	_sounds.buzz(30)
	if _is_gift:
		hide()
		bought.emit(good)
		left.emit()
		return
	_sounds.play(&"coin")
	bought.emit(good)
	_fill.call_deferred()  # not while its own button is still being tapped


func _price_tag(gold: int, colour: Color, font_size: int) -> HBoxContainer:
	var tag := HBoxContainer.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_constant_override("separation", 10)
	tag.add_child(make_picture("chests/coin", Vector2.ONE * COIN))
	var number := LevelCard.make_line(str(gold), font_size, colour)
	number.autowrap_mode = TextServer.AUTOWRAP_OFF
	number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag.add_child(number)
	return tag


## In square pixels, with its own shape.
static func make_picture(path: String, room: Vector2) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = load(ART + path + ".png")
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = room
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture
