class_name Scenery
extends RefCounted
## Decides which pictures stand where: the things drawn on the map, and thick forest all round it.

const ART := "res://assets/art/greenwood/"
const FOREST_WIDTH := 22.0
const FOREST_STEP := 1.35
const FOREST_TREES: Array[StringName] = [
	&"tree_oak", &"tree_oak", &"tree_oak", &"tree_willow", &"tree_maple", &"tree_maple", &"tree_yew", &"tree_elder"]

## Each: {picture: StringName, foot: Vector3}
var items: Array[Dictionary] = []

var _luck := RandomNumberGenerator.new()


func _init(map: GroundMap, luck_seed: int) -> void:
	_luck.seed = luck_seed
	for row: int in map.rows:
		for column: int in map.columns:
			var letter := map.thing_at(column, row)
			if letter.is_empty():
				continue
			var choices: Array = GroundMap.THINGS[letter]
			_add(StringName(choices[_luck.randi() % choices.size()]), column + 0.5, row + 0.6, 0.3)
	_add_forest(map)


## Every picture the things and the forest can use.
static func pictures() -> Dictionary:
	var found: Dictionary = {}
	for choices: Array in GroundMap.THINGS.values():
		for picture: String in choices:
			found[StringName(picture)] = load(ART + picture + ".png")
	return found


func _add_forest(map: GroundMap) -> void:
	var inside := Rect2(0.0, 0.0, map.columns, map.rows)
	var z := -FOREST_WIDTH
	while z < map.rows + FOREST_WIDTH:
		var x := -FOREST_WIDTH
		while x < map.columns + FOREST_WIDTH:
			if not inside.grow(0.4).has_point(Vector2(x, z)):
				var tree := FOREST_TREES[_luck.randi() % FOREST_TREES.size()]
				_add(tree if _luck.randf() < 0.8 else &"bush", x, z, 0.35)
			x += FOREST_STEP
		z += FOREST_STEP


func _add(picture: StringName, x: float, z: float, loose: float) -> void:
	items.append({"picture": picture, "foot": Vector3(
		x + _luck.randf_range(-loose, loose), 0.0, z + _luck.randf_range(-loose, loose))})
