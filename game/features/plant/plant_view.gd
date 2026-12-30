class_name PlantView
extends Node3D
## The garlic plant next to the campfire. It is bigger with every upgrade.

const PLACE := Vector2(-2.9, -0.25)  # from where the hero starts
const ART := "res://assets/art/plant/plant_%02d.png"
const MOST := 25  # the last picture

var start := Vector2.ZERO

var _plant: SpriteBatch


func _init() -> void:
	var pictures: Dictionary = {}
	for number: int in MOST + 1:
		var picture: Texture2D = load(ART % number)
		pictures[_name(number)] = picture
	_plant = SpriteBatch.new(SpriteSheet.new(pictures), 1)
	_plant.let_glow(0.35)  # you should always find it
	add_child(_plant)


## Call it once a frame.
func show_plant() -> void:
	var foot := foot_at()
	_plant.multimesh.visible_instance_count = 0
	_plant.add(_name(_number()), foot)


func foot_at() -> Vector3:
	return Vector3(start.x + PLACE.x, 0.0, start.y + PLACE.y)


func _number() -> int:
	return ceili(float(Plant.size()) / Plant.ids().size() * MOST)


func _name(number: int) -> StringName:
	return StringName("plant_%d" % number)
