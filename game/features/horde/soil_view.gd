class_name SoilView
extends SpriteBatch
## The soil that moves where someone is about to come up, and stays there for a moment after it. In shallow water
## there are bubbles instead.

const ART := "res://assets/art/effects/soil_%d.png"
const BUBBLES := "res://assets/art/marsh/bubbles_%d.png"
const DRY := 0.2  # metres; so they are on the water and not in it
const MOST := 140
const MOVES_PER_SECOND := 9.0
const GLOW := 0.6


func _init() -> void:
	var pictures: Dictionary = {}
	for number: int in 4:
		pictures[StringName(str(number))] = load(ART % number)
		pictures[StringName("wet_%d" % number)] = load(BUBBLES % number)
	super(SpriteSheet.new(pictures), MOST)
	never_hide()
	let_glow(GLOW)
	bring_forward(0.3)


## Of those that come up, and of the moles under the ground. No diggers: nothing to see. between: how far we are to the next tick.
func show_soil(diggers: Diggers, burrows: Burrows, between: float) -> void:
	multimesh.visible_instance_count = 0
	if diggers == null:
		return
	for one: Diggers.Digger in diggers.all:
		if multimesh.visible_instance_count == MOST:
			return
		if one.is_wet:
			add(StringName("wet_%d" % picture_at(one.age)), Vector3(one.place.x, DRY, one.place.y))
		else:
			add(StringName(str(picture_at(one.age))), Vector3(one.place.x, 0.0, one.place.y))
	for bit: Dictionary in burrows.trail:
		_heap(1 if bit.age < Diggers.SOIL_STAYS * 0.4 else 0, bit.place)
	for mole: Burrows.Mole in burrows.all:
		var place := mole.old.lerp(mole.place, between)
		if mole.shakes > 0.0:  # a ring of soil that moves: here it comes
			for side: int in 3:
				_heap(2 + int(mole.shakes * 14.0 + side) % 2, place + Vector2.from_angle(TAU * side / 3.0 + 0.5) * 0.4)
		_heap(2 + int(mole.shakes * 14.0 + place.length() * 2.0) % 2, place)


func _heap(picture: int, place: Vector2) -> void:
	if multimesh.visible_instance_count < MOST:
		add(StringName(str(picture)), Vector3(place.x, 0.0, place.y))


## A crack, then a heap that keeps moving until someone is out, and then sinks back.
static func picture_at(age: float) -> int:
	if age < 0.3:
		return 0
	var out := Diggers.WARNING + Diggers.RISING
	if age < out:
		return 2 + int(age * MOVES_PER_SECOND) % 2 if age > 0.5 else 1
	return 1 if age < out + Diggers.SOIL_STAYS * 0.6 else 0
