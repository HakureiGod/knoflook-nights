class_name BoardView
extends Node3D
## The notice board by the campfire, with a balloon when you have reached a goal that you haven't looked at yet, or there are new ones for today. When
## all goals are done, a golden garlic stands behind the fire.

const PLACE := Vector2(4.35, -0.2)  # from where the hero starts
const STATUE_PLACE := Vector2(3.0, -2.6)
const ART := "res://assets/art/goals/"
const BALLOON := &"balloon_new"

var start := Vector2.ZERO
var shows_balloon: bool = false

var _tall: float  # metres
var _things: SpriteBatch
var _balloon: SpriteBatch
var _seconds: float = 0.0


func _init() -> void:
	var board: Texture2D = load(ART + "board.png")
	_tall = board.get_height() / FieldCamera.PIXELS_PER_METRE
	_things = SpriteBatch.new(SpriteSheet.new({&"board": board, &"statue": load(ART + "statue.png")}), 2)
	_things.let_glow(0.35)  # you should always find it
	add_child(_things)
	_balloon = SpriteBatch.new(SpriteSheet.new({BALLOON: load(VisitorView.ART + BALLOON + ".png")}), 1)
	_balloon.let_glow(1.0)
	_balloon.bring_forward(1.0)
	add_child(_balloon)


## Call it once a frame.
func show_board(delta: float) -> void:
	_seconds += delta
	_things.multimesh.visible_instance_count = 0
	_things.add(&"board", foot_at())
	if Goals.is_all_done():
		_things.add(&"statue", Vector3(start.x + STATUE_PLACE.x, 0.0, start.y + STATUE_PLACE.y))
	_balloon.multimesh.visible_instance_count = 0
	if shows_balloon and (Memory.reached.size() > Memory.looked_at or Daily.is_news()):
		_balloon.add(BALLOON, foot_at() + Vector3(0.0, _tall + 0.2 + 0.1 * sin(_seconds * 4.0), 0.0))


func foot_at() -> Vector3:
	return Vector3(start.x + PLACE.x, 0.0, start.y + PLACE.y)


## Metres.
func tall() -> float:
	return _tall
