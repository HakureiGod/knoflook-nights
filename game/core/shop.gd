class_name Shop
extends RefCounted
## What one merchant sells: a few things, picked from the list in data/shop.json. Each can be bought once.
## The Worker's thanks are the same, from data/thanks.json: there you take one, for nothing.
##
## A new thing to sell is one more line in that list. What "does" can be: drop (a find that lies ready),
## level (a level for a weapon you carry), most_health, chest, gold and soup (heals fully, and more health). TestField carries them out.

const FILE := "res://data/shop.json"
const THANKS := "res://data/thanks.json"

class Good:
	var id: StringName
	var name: String
	var text: String
	var icon: String  ## in assets/art, without .png
	var price: int
	var does: StringName
	var what: StringName = &""  ## which find, or which weapon
	var amount: int = 0
	var is_sold: bool = false

var goods: Array[Good] = []

var _price_part: float  # times the price in the list: more every minute, as the hero finds more gold
var _luck := RandomNumberGenerator.new()


## seconds: how late in the night it is.
func _init(build: Build, luck_seed: int = 1, seconds: float = 0.0, file: String = FILE) -> void:
	_luck.seed = luck_seed
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	_price_part = 1.0 + float(data.get("dearer", 0.0)) * seconds / 60.0
	var left: Array = data.goods.duplicate()
	while goods.size() < int(data.shown) and not left.is_empty():
		var entry: Dictionary = left.pop_at(_pick(left))
		var good := _read(entry, build)
		if good != null:
			goods.append(good)


func lower_prices(part: float) -> void:
	for good: Good in goods:
		good.price = maxi(1, roundi(good.price * part))


## Pays for it. Returns whether that worked.
func buy(good: Good, build: Build) -> bool:
	if good.is_sold or build.gold < good.price:
		return false
	build.gold -= good.price
	good.is_sold = true
	return true


func is_sold_out() -> bool:
	return goods.all(func(good: Good) -> bool: return good.is_sold)


## Null when it's of no use now.
func _read(entry: Dictionary, build: Build) -> Good:
	var good := Good.new()
	good.id = StringName(entry.id)
	good.name = entry.name
	good.text = entry.text
	good.icon = entry.icon
	good.price = roundi(entry.price * _price_part)
	good.does = StringName(entry.does)
	good.what = StringName(entry.get("what", ""))
	good.amount = int(entry.get("amount", 0))
	if good.does == &"level":
		var levels := build.next_weapon_levels()
		if levels.is_empty():
			return null
		var card := levels[_luck.randi() % levels.size()]
		good.name = "%s, level %d" % [card.name, card.level]
		good.text = card.text
		good.icon = "icons/" + card.id
		good.what = card.id
	return good


func _pick(entries: Array) -> int:
	var total := 0.0
	for entry: Dictionary in entries:
		total += entry.weight
	var ticket := _luck.randf() * total
	for number: int in entries.size():
		ticket -= entries[number].weight
		if ticket < 0.0:
			return number
	return entries.size() - 1
