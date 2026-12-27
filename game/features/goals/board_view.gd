class_name BoardView
extends Node3D
## The notice board by the campfire, and once all goals are done, a golden garlic behind the fire.

const PLACE := Vector2(4.35, -0.2)  # from where the hero starts
const STATUE_PLACE := Vector2(3.0, -2.6)
const ART := "res://assets/art/goals/"

var start := Vector2.ZERO

var _things: SpriteBatch


func _init() -> void:
	var board: Texture2D = load(ART + "board.png")
	_things = SpriteBatch.new(SpriteSheet.new({&"board": board, &"statue": load(ART + "statue.png")}), 2)
	_things.let_glow(0.35)  # you should always find it
	add_child(_things)


## Call it once a frame.
func show_board() -> void:
	_things.multimesh.visible_instance_count = 0
	_things.add(&"board", foot_at())
	if Goals.is_all_done():
		_things.add(&"statue", Vector3(start.x + STATUE_PLACE.x, 0.0, start.y + STATUE_PLACE.y))


func foot_at() -> Vector3:
	return Vector3(start.x + PLACE.x, 0.0, start.y + PLACE.y)
