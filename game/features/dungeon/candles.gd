class_name Candles
extends SpriteBatch
## Standing candles that flicker, each a little differently.

const PICTURES := 4
const PER_SECOND := 7.0

var _seconds: float = 0.0


func _init(room: int) -> void:
	var pictures: Dictionary = {}
	for number: int in PICTURES:
		pictures[StringName("candle_%d" % number)] = load("res://assets/art/dungeon/candle_%d.png" % number)
	super(SpriteSheet.new(pictures), room)
	let_glow(0.8)


func put(places: PackedVector2Array) -> void:
	multimesh.visible_instance_count = 0
	for place: Vector2 in places:
		add(&"candle_0", Vector3(place.x, 0.0, place.y))


## Call it once a frame.
func flicker(delta: float) -> void:
	_seconds += delta
	for number: int in multimesh.visible_instance_count:
		show_picture(number, StringName("candle_%d" % ((int(_seconds * PER_SECOND) + number * 3) % PICTURES)))
