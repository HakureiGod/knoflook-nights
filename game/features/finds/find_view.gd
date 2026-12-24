class_name FindView
extends SpriteBatch
## Draws the food, magnets and bombs on the ground, bright in the dark and bobbing a little.

const ART := "res://assets/art/finds/"
const MOST := 24
const IN_FRONT := 2.5  # metres; a tree must not hide it
const HOP_HEIGHT := 1.6
const BOB := 0.14  # metres
const BOBS_PER_SECOND := 0.8

var _finds: Finds


func _init() -> void:
	super(SpriteSheet.new({Finds.FOOD: load(ART + "food.png"), Finds.MAGNET: load(ART + "magnet.png"),
		Finds.BOMB: load(ART + "bomb.png"), Finds.GRAVE_CANDLE: load(ART + "grave_candle.png")}), MOST)
	let_glow(1.0)
	bring_forward(IN_FRONT)


func use(finds: Finds) -> void:
	_finds = finds


func show_finds() -> void:
	multimesh.visible_instance_count = 0
	for find: Finds.Find in _finds.lying.slice(-MOST):
		var hop := minf(find.age / Finds.LANDED, 1.0)
		var bob := BOB * (1.0 - cos((find.age - Finds.LANDED) * BOBS_PER_SECOND * TAU)) if hop >= 1.0 else 0.0
		add(find.kind, Vector3(find.place.x, 4.0 * hop * (1.0 - hop) * HOP_HEIGHT + bob, find.place.y))
