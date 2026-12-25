class_name SoilView
extends SpriteBatch
## The soil that moves where someone is about to come up, and stays there for a moment after it.

const ART := "res://assets/art/effects/soil_%d.png"
const MOST := 90
const MOVES_PER_SECOND := 9.0
const GLOW := 0.45


func _init() -> void:
	var pictures: Dictionary = {}
	for number: int in 4:
		pictures[StringName(str(number))] = load(ART % number)
	super(SpriteSheet.new(pictures), MOST)
	never_hide()
	let_glow(GLOW)
	bring_forward(0.3)


## No diggers: nothing to see.
func show_soil(diggers: Diggers) -> void:
	multimesh.visible_instance_count = 0
	if diggers == null:
		return
	for one: Diggers.Digger in diggers.all:
		if multimesh.visible_instance_count == MOST:
			return
		add(StringName(str(picture_at(one.age))), Vector3(one.place.x, 0.0, one.place.y))


## A crack, then a heap that keeps moving until someone is out, and then sinks back.
static func picture_at(age: float) -> int:
	if age < 0.3:
		return 0
	var out := Diggers.WARNING + Diggers.RISING
	if age < out:
		return 2 + int(age * MOVES_PER_SECOND) % 2 if age > 0.5 else 1
	return 1 if age < out + Diggers.SOIL_STAYS * 0.6 else 0
