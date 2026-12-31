class_name Winners
extends RefCounted
## Who was number one last week, in each list, as the server told it. One of them stands in the village as a statue,
## every day another one.

class Winner:
	var list: String  ## see Ranks
	var id: String
	var name: String
	var look: String  ## with a hat and a colour

static var all: Array[Winner] = []
static var week: int = 0  ## that they are of; 0 when nobody asked yet


static func use(sent: Array, of_week: int) -> void:
	week = of_week
	all.clear()
	for one: Variant in sent:
		if one is Dictionary:
			var winner := Winner.new()
			winner.list = str(one.get("list", ""))
			winner.id = str(one.get("id", ""))
			winner.name = str(one.get("name", ""))
			winner.look = str(one.get("look", "")).trim_suffix("/" + Ranks.HARD)
			all.append(winner)


static func forget() -> void:
	week = 0
	all.clear()


## null: nobody yet.
static func today() -> Winner:
	return all[posmod(Daily.date(), all.size())] if not all.is_empty() else null
