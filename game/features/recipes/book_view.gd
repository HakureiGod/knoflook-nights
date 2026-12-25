class_name BookView
extends Node3D
## The recipe book on its stump by the campfire, with a balloon when it has a recipe that you haven't read yet. A full
## book is golden.

const PLACE := Vector2(-1.45, 1.9)  # from where the hero starts
const ON_STUMP := 0.46  # metres
const ART := "res://assets/art/recipes/"

var start := Vector2.ZERO
var shows_balloon: bool = false

var _tall: float  # metres
var _things: SpriteBatch
var _balloon: SpriteBatch
var _seconds: float = 0.0


func _init() -> void:
	var book: Texture2D = load(ART + "book.png")
	_tall = ON_STUMP + book.get_height() / FieldCamera.PIXELS_PER_METRE
	_things = SpriteBatch.new(SpriteSheet.new({&"stump": load(Camp.STUMP), &"book": book, &"book_gold": load(ART + "book_gold.png")}), 2)
	_things.let_glow(0.35)  # you should always find it
	add_child(_things)
	_balloon = SpriteBatch.new(SpriteSheet.new({BoardView.BALLOON: load(VisitorView.ART + BoardView.BALLOON + ".png")}), 1)
	_balloon.let_glow(1.0)
	_balloon.bring_forward(1.0)
	add_child(_balloon)


## Call it once a frame.
func show_book(delta: float) -> void:
	_seconds += delta
	_things.multimesh.visible_instance_count = 0
	_things.add(&"stump", foot_at())
	_things.add(&"book_gold" if Recipes.is_full() else &"book", foot_at() + Vector3(0.0, ON_STUMP, 0.05))
	_balloon.multimesh.visible_instance_count = 0
	if shows_balloon and Memory.recipes.size() > Memory.read_recipes:
		_balloon.add(BoardView.BALLOON, foot_at() + Vector3(0.0, _tall + 0.2 + 0.1 * sin(_seconds * 4.0), 0.0))


func foot_at() -> Vector3:
	return Vector3(start.x + PLACE.x, 0.0, start.y + PLACE.y)


## Metres.
func tall() -> float:
	return _tall
