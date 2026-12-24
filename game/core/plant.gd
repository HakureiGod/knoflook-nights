class_name Plant
extends RefCounted
## The garlic plant by the campfire: upgrades that stay, bought with the gold of all nights. It has paths, and on each
## of them you buy from the bottom to the top. The list is data/plant.json; what you have is kept by Memory.
##
## Memory also keeps what you paid, so you always get exactly that back, also after a price has changed.

const FILE := "res://data/plant.json"

class Upgrade:
	var id: StringName
	var name: String
	var text: String
	var icon: String  ## in assets/art, without .png
	var boosts: StringName  ## anything Build knows, or what TestField._use_plant knows
	var part: float
	var price: int
	var is_big: bool  ## at the end of a path: it changes how a night goes

class Path:
	var name: String
	var upgrades: Array[Upgrade] = []

static var paths: Array[Path] = _load_all()


static func ids() -> Array[StringName]:
	var all: Array[StringName] = []
	for path: Path in paths:
		for upgrade: Upgrade in path.upgrades:
			all.append(upgrade.id)
	return all


static func has(id: StringName) -> bool:
	return Memory.grown.has(id)


## The first one on its path that you don't have yet.
static func is_next(upgrade: Upgrade) -> bool:
	for path: Path in paths:
		for one: Upgrade in path.upgrades:
			if not has(one.id):
				if one == upgrade:
					return true
				break
	return false


static func can_buy(upgrade: Upgrade) -> bool:
	return is_next(upgrade) and Memory.gold >= upgrade.price


static func can_buy_something() -> bool:
	return paths.any(func(path: Path) -> bool: return path.upgrades.any(can_buy))


## Returns whether it was bought.
static func buy(upgrade: Upgrade) -> bool:
	if not can_buy(upgrade):
		return false
	var grown := Memory.grown.duplicate()
	grown[upgrade.id] = upgrade.price
	Memory.keep_plant(grown, Memory.gold - upgrade.price)
	return true


## All the gold you spent, back again. The plant is a sprout once more. Returns how much it was.
static func take_back() -> int:
	var spent := spent_gold()
	var nothing: Dictionary[StringName, int] = {}
	Memory.keep_plant(nothing, Memory.gold + spent)
	return spent


static func spent_gold() -> int:
	var spent := 0
	for id: StringName in Memory.grown:
		spent += Memory.grown[id]
	return spent


## How many you have: how big it is.
static func size() -> int:
	return Memory.grown.size()


## What everything you have gives together: what to how much.
static func gifts() -> Dictionary:
	var all: Dictionary = {}
	for path: Path in paths:
		for upgrade: Upgrade in path.upgrades:
			if has(upgrade.id):
				all[upgrade.boosts] = all.get(upgrade.boosts, 0.0) + upgrade.part
	return all


static func _load_all() -> Array[Path]:
	var found: Array[Path] = []
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for entry: Dictionary in data.paths:
		var path := Path.new()
		path.name = entry.name
		for one: Dictionary in entry.upgrades:
			var upgrade := Upgrade.new()
			upgrade.id = StringName(one.id)
			upgrade.name = one.name
			upgrade.text = one.text
			upgrade.icon = one.icon
			upgrade.boosts = StringName(one.boosts)
			upgrade.part = one.part
			upgrade.price = int(one.price)
			upgrade.is_big = one.get("big", false)
			path.upgrades.append(upgrade)
		found.append(path)
	return found
