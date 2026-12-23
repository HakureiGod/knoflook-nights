class_name CloveView
extends SpriteBatch
## Draws the cloves on the ground. The more a clove is worth, the bigger or shinier it looks.

const ART := "res://assets/art/cloves/"
const PICTURES: Array[StringName] = [&"clove", &"clove_big", &"clove_gold"]
const WORTH_BIG := 3
const WORTH_GOLD := 10
const GLOW := 0.7
const HOP_HEIGHT := 0.9
const FLOAT_HEIGHT := 0.35  # while it flies to the hero

var _cloves: Cloves


func _init(cloves: Cloves) -> void:
	_cloves = cloves
	super(SpriteSheet.new(_load_pictures()), Cloves.MOST)
	let_glow(GLOW)


func _load_pictures() -> Dictionary:
	var pictures: Dictionary = {}
	for picture: StringName in PICTURES:
		pictures[picture] = load(ART + picture + ".png")
	return pictures


func _picture(worth: int) -> StringName:
	return picture_for(worth)


static func picture_for(worth: int) -> StringName:
	return PICTURES[0 if worth < WORTH_BIG else 1 if worth < WORTH_GOLD else 2]


## between: how far we are from the last tick (0) to the next (1).
func show_cloves(between: float) -> void:
	multimesh.visible_instance_count = _cloves.count
	for i: int in _cloves.count:
		var height := 0.0
		var hop := (_cloves.age[i] + between * Horde.TICK) / Cloves.LANDED
		if _cloves.speed[i] > 0.0:
			height = FLOAT_HEIGHT
		elif hop < 1.0:
			height = 4.0 * hop * (1.0 - hop) * HOP_HEIGHT
		move(i, Vector3(lerpf(_cloves.old_x[i], _cloves.x[i], between), height,
			lerpf(_cloves.old_z[i], _cloves.z[i], between)))
		show_picture(i, _picture(_cloves.worth[i]))
