class_name ChestView
extends SpriteBatch
## Draws the chests on the ground, bright in the dark.

const ART := "res://assets/art/chests/"
const MOST := 12
const IN_FRONT := 2.5  # metres; a tree must not hide it
const HOP_HEIGHT := 1.6

var _chests: Chests


func _init() -> void:
	super(SpriteSheet.new({&"chest": load(ART + "chest.png"), &"golden": load(ART + "golden_chest.png")}), MOST)
	let_glow(1.0)
	bring_forward(IN_FRONT)


func use(chests: Chests) -> void:
	_chests = chests


func show_chests() -> void:
	multimesh.visible_instance_count = 0
	for chest: Chests.Chest in _chests.lying.slice(0, MOST):
		var hop := minf(chest.age / Chests.LANDED, 1.0)
		add(&"golden" if chest.is_golden else &"chest", Vector3(chest.place.x, 4.0 * hop * (1.0 - hop) * HOP_HEIGHT, chest.place.y))
