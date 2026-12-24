class_name Scenery
extends RefCounted
## Decides which pictures stand where: the things of the map, each a little beside the middle of its square.

const ART := "res://assets/art/greenwood/"
const LOOSE := 0.3  # metres


## Each: {picture: StringName, foot: Vector3}. The same squares always give the same pictures.
static func items_in(map: GroundMap, area: Rect2i) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(area)
	for row: int in range(area.position.y, area.end.y):
		for column: int in range(area.position.x, area.end.x):
			var letter := map.thing_at(column, row)
			if letter.is_empty():
				continue
			var choices: Array = GroundMap.THINGS[letter]
			var item := {"picture": StringName(choices[luck.randi() % choices.size()]), "foot": Vector3(
				column + 0.5 + luck.randf_range(-LOOSE, LOOSE), 0.0, row + 0.6 + luck.randf_range(-LOOSE, LOOSE))}
			if not map.is_cleared(column, row):  # after the luck, so the others stay the same
				items.append(item)
	return items


## Every picture the things can use.
static func pictures() -> Dictionary:
	var found: Dictionary = {}
	for choices: Array in GroundMap.THINGS.values():
		for picture: String in choices:
			found[StringName(picture)] = load(ART + picture + ".png")
	return found
