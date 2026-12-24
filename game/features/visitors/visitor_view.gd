class_name VisitorView
extends SpriteBatch
## Draws the visitor with a little balloon over their head, and a puff of smoke when they come and go. They
## have the same light edge as the hero: a friend.

const ART := "res://assets/art/visitors/"
const IN_FRONT := 2.5  # metres; a tree must not hide them
const HOP_HEIGHT := 1.4
const SWAY := 0.07  # metres
const SWAYS_PER_SECOND := 0.7
const BALLOON_ABOVE := 1.55  # metres
const BALLOON_BOB := 0.08
const PUFFS := 9
const PUFF_SECONDS := 0.5
const PUFF_REACH := 0.95  # metres
const PUFF_SIZES: Array[int] = [7, 5, 3]  # pixels; they get smaller
const SMOKE := Color("e4e8f4")
const SMOKE_EDGE := Color("9aa4c4")

var _visitors: Visitors
var _puffs: Array[Dictionary] = []  # place, age


func _init() -> void:
	var pictures: Dictionary = {}
	for kind: Visitors.Kind in Visitors.new().kinds:
		for look: StringName in kind.looks:
			pictures[look] = Outline.around(load(ART + look + ".png"), Color.WHITE)
	for balloon: StringName in [&"balloon_new", &"balloon_met", &"balloon_shop"]:
		pictures[balloon] = load(ART + balloon + ".png")
	for size: int in PUFF_SIZES:
		pictures[_puff_name(size)] = ImageTexture.create_from_image(_smoke(size))
	super(SpriteSheet.new(pictures), 2 + PUFFS * 2)
	let_glow(1.0)
	bring_forward(IN_FRONT)


func use(visitors: Visitors) -> void:
	_visitors = visitors
	_puffs.clear()


func puff(place: Vector2) -> void:
	if _puffs.size() < 2:
		_puffs.append({"place": place, "age": 0.0})


## Call it once a frame.
func show_visitors(delta: float) -> void:
	multimesh.visible_instance_count = 0
	var guest := _visitors.guest
	if guest != null:
		var hop := minf(guest.age / Visitors.LANDED, 1.0)
		var height := 4.0 * hop * (1.0 - hop) * HOP_HEIGHT
		if hop >= 1.0:
			height = absf(sin(guest.age * SWAYS_PER_SECOND * TAU)) * SWAY
			var bob := sin(guest.age * SWAYS_PER_SECOND * TAU) * BALLOON_BOB
			var balloon := &"balloon_met" if guest.is_met else &"balloon_new"
			add(&"balloon_shop" if guest.kind.does == &"shop" else balloon,
				Vector3(guest.place.x, BALLOON_ABOVE + bob, guest.place.y))
		add(guest.look, Vector3(guest.place.x, height, guest.place.y))
	for one: Dictionary in _puffs:
		one.age += delta
		var part: float = minf(one.age / PUFF_SECONDS, 1.0)
		var size := PUFF_SIZES[mini(int(part * PUFF_SIZES.size()), PUFF_SIZES.size() - 1)]
		for number: int in PUFFS:
			var way := Vector2.from_angle(TAU * number / PUFFS) * PUFF_REACH * (1.0 - (1.0 - part) * (1.0 - part))
			add(_puff_name(size), Vector3(one.place.x + way.x, 0.45 + 0.3 * (number % 3) + 0.3 * part, one.place.y + way.y * 0.6))
	_puffs = _puffs.filter(func(one: Dictionary) -> bool: return one.age < PUFF_SECONDS)


static func _smoke(size: int) -> Image:
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var middle := Vector2.ONE * (size - 1) / 2.0
	for y: int in size:
		for x: int in size:
			var away := Vector2(x, y).distance_to(middle)
			if away <= size / 2.0:
				image.set_pixel(x, y, SMOKE_EDGE if y > middle.y and away > size / 2.0 - 1.2 else SMOKE)
	return image


static func _puff_name(size: int) -> StringName:
	return StringName("puff_%d" % size)
