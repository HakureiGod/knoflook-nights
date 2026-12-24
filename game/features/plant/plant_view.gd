class_name PlantView
extends Node3D
## The garlic plant next to the campfire. It is bigger with every upgrade, and a balloon shows when you can buy one.

const PLACE := Vector2(-2.9, -0.25)  # from where the hero starts
const ART := "res://assets/art/plant/plant_%02d.png"
const MOST := 25  # the last picture
const BALLOON := &"balloon_shop"

var start := Vector2.ZERO
var shows_balloon: bool = false

var _tall: Array[float] = []  # metres
var _plant: SpriteBatch
var _balloon: SpriteBatch
var _seconds: float = 0.0


func _init() -> void:
	var pictures: Dictionary = {}
	for number: int in MOST + 1:
		var picture: Texture2D = load(ART % number)
		pictures[_name(number)] = picture
		_tall.append(picture.get_height() / FieldCamera.PIXELS_PER_METRE)
	_plant = SpriteBatch.new(SpriteSheet.new(pictures), 1)
	_plant.let_glow(0.35)  # you should always find it
	add_child(_plant)
	_balloon = SpriteBatch.new(SpriteSheet.new({BALLOON: load(VisitorView.ART + BALLOON + ".png")}), 1)
	_balloon.let_glow(1.0)
	_balloon.bring_forward(1.0)
	add_child(_balloon)


## Call it once a frame.
func show_plant(delta: float) -> void:
	_seconds += delta
	var foot := foot_at()
	_plant.multimesh.visible_instance_count = 0
	_plant.add(_name(_number()), foot)
	_balloon.multimesh.visible_instance_count = 0
	if shows_balloon and Plant.can_buy_something():
		_balloon.add(BALLOON, foot + Vector3(0.0, tall() + 0.35 + 0.1 * sin(_seconds * 4.0), 0.0))


func foot_at() -> Vector3:
	return Vector3(start.x + PLACE.x, 0.0, start.y + PLACE.y)


## Metres.
func tall() -> float:
	return _tall[_number()]


func _number() -> int:
	return mini(Plant.size(), MOST)


func _name(number: int) -> StringName:
	return StringName("plant_%d" % number)
