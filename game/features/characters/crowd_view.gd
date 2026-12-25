class_name CrowdView
extends Node3D
## The others at the campfire while you play as one of them: they warm themselves, hop a little and look around.
## Who you don't have yet stands as a dark shape at the edge of the light, with a coin once you can buy them.

const SEATS: Array[Vector2] = [Vector2(0.55, 1.35), Vector2(2.95, 1.15), Vector2(1.75, 1.75), Vector2(3.1, -0.75), Vector2(0.75, -0.95)]
const SHADOWS: Array[Vector2] = [Vector2(-1.2, 1.9), Vector2(-2.3, 1.2), Vector2(-0.9, 1.85), Vector2(4.5, 1.4), Vector2(-1.5, -1.25)]
const FIRE := 1.7  # they look at it: metres to the right of where the hero sits
const DARK := Color("141c2e")
const DARK_EDGE := Color("46587a")
const BALLOON := &"balloon_shop"
const CYCLE := 5.0  # seconds
const HOP := 0.3
const HOP_HEIGHT := 0.22

var start := Vector2.ZERO
var shows_balloons: bool = false

var _people: SpriteBatch
var _balloons: SpriteBatch
var _seconds: float = 0.0
var _tall: Dictionary[StringName, float] = {}  # metres


func _init() -> void:
	var pictures: Dictionary = {}
	for one: Characters.Character in Characters.all:
		pictures.merge(Hero.pictures_of(one))
		var picture: Texture2D = load(ShopScreen.ART + one.picture + ".png")
		_tall[one.id] = picture.get_height() / FieldCamera.PIXELS_PER_METRE
		pictures[_dark(one)] = Outline.around(_shape_of(picture), DARK_EDGE)
	_people = SpriteBatch.new(SpriteSheet.new(pictures), Characters.all.size())
	_people.let_glow(0.75)
	add_child(_people)
	_balloons = SpriteBatch.new(SpriteSheet.new({BALLOON: load(VisitorView.ART + BALLOON + ".png")}), Characters.all.size())
	_balloons.let_glow(1.0)
	_balloons.bring_forward(1.0)
	add_child(_balloons)


## Call it once a frame.
func show_crowd(delta: float) -> void:
	_seconds += delta
	_people.multimesh.visible_instance_count = 0
	_balloons.multimesh.visible_instance_count = 0
	for number: int in Characters.all.size():
		var one := Characters.all[number]
		if one == Characters.current():
			continue
		if not Characters.has(one):
			var shadow := _at(SHADOWS[number])
			_people.add(_dark(one), shadow)
			if shows_balloons and Characters.can_buy(one):
				_balloons.add(BALLOON, shadow + Vector3(0.0, _tall[one.id] + 0.25 + 0.1 * sin(_seconds * 4.0), 0.0))
			continue
		var age := fmod(_seconds + number * 1.73, CYCLE)
		var hop := sin(fmod(age, HOP) / HOP * PI) * HOP_HEIGHT if age < HOP * 2.0 else 0.0
		var looks_right := SEATS[number].x < FIRE
		if age > 3.4 and age < 4.5:  # looks around
			looks_right = not looks_right
		_people.add(StringName(one.id + ("_right" if looks_right else "_left")), _at(SEATS[number]) + Vector3(0.0, hop, 0.0))


func _at(spot: Vector2) -> Vector3:
	return Vector3(start.x + spot.x, 0.0, start.y + spot.y)


static func _dark(one: Characters.Character) -> StringName:
	return StringName(one.id + "_dark")


static func _shape_of(picture: Texture2D) -> ImageTexture:
	var image := picture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).a > 0.5:
				image.set_pixel(x, y, DARK)
	return ImageTexture.create_from_image(image)
