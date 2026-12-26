class_name Scenery
extends RefCounted
## Decides which pictures stand where: the things of the map, each a little beside the middle of its square.

const ART := "res://assets/art/greenwood/"
const OWN_ART: Array[String] = ["mine", "marsh"]  # pictures that begin with one of these are in a folder of their own
const LAMP := "mine_lamp"
const LOOSE := 0.3  # metres
const MIRRORED := "_mirrored"  # half of the trees, so they don't all look the same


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
			var picture: String = choices[luck.randi() % choices.size()]
			if _is_tree(picture) and hash(Vector2i(column, row)) % 2 == 0:
				picture += MIRRORED
			var item := {"picture": StringName(picture), "foot": Vector3(
				column + 0.5 + luck.randf_range(-LOOSE, LOOSE), 0.0, row + 0.6 + luck.randf_range(-LOOSE, LOOSE))}
			if picture == LAMP:  # it hangs on the wall behind it
				item.foot = Vector3(column + 0.5, 0.0, row + 0.08)
			if not map.is_cleared(column, row):  # after the luck, so the others stay the same
				items.append(item)
	return items


## Every picture the things can use.
static func pictures() -> Dictionary:
	var found: Dictionary = {}
	for choices: Array in GroundMap.THINGS.values():
		for picture: String in choices:
			found[StringName(picture)] = load(_file(picture))
			if _is_tree(picture):
				found[StringName(picture + MIRRORED)] = _mirrored(found[StringName(picture)])
	return found


static func _file(picture: String) -> String:
	for folder: String in OWN_ART:
		if picture.begins_with(folder + "_"):
			return "res://assets/art/%s/%s.png" % [folder, picture.trim_prefix(folder + "_")]
	return ART + picture + ".png"


static func _is_tree(picture: String) -> bool:
	return picture.trim_prefix("marsh_").begins_with("tree_")


static func _mirrored(picture: Texture2D) -> ImageTexture:
	var image := picture.get_image()
	image.flip_x()
	return ImageTexture.create_from_image(image)
