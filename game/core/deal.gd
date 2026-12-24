class_name Deal
extends RefCounted
## What the stranger offers: something strong, with a downside, both for the rest of the night. The list is
## data/deals.json. What it boosts can be anything Build knows, also by less than nothing; harm is how much hits hurt.

const FILE := "res://data/deals.json"

var id: StringName
var gift: String
var price: String
var icon: String  ## in assets/art, without .png
var boosts: Dictionary = {}  ## what to which part, like 0.5 for half more
var health: float = 0.0  ## the part of the most health that is added


static func load_all() -> Array[Deal]:
	var deals: Array[Deal] = []
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for entry: Dictionary in data.deals:
		var deal := Deal.new()
		deal.id = StringName(entry.id)
		deal.gift = entry.gift
		deal.price = entry.price
		deal.icon = entry.icon
		deal.health = entry.get("health", 0.0)
		for what: String in entry.boosts:
			deal.boosts[StringName(what)] = float(entry.boosts[what])
		deals.append(deal)
	return deals


## One that wasn't made yet tonight, or null.
static func pick(build: Build, luck_seed: int) -> Deal:
	var left := load_all().filter(func(deal: Deal) -> bool:
		return not build.deals.any(func(made: Deal) -> bool: return made.id == deal.id))
	return null if left.is_empty() else left[absi(luck_seed) % left.size()]
