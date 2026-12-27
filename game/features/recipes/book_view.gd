class_name BookView
extends Node3D
## The recipe book on its stump by the campfire, golden once it is full.

const PLACE := Vector2(-1.45, 1.9)  # from where the hero starts
const ON_STUMP := 0.46  # metres
const ART := "res://assets/art/recipes/"

var start := Vector2.ZERO

var _things: SpriteBatch


func _init() -> void:
	var book: Texture2D = load(ART + "book.png")
	_things = SpriteBatch.new(SpriteSheet.new({&"stump": load(Camp.STUMP), &"book": book, &"book_gold": load(ART + "book_gold.png")}), 2)
	_things.let_glow(0.35)  # you should always find it
	add_child(_things)


## Call it once a frame.
func show_book() -> void:
	_things.multimesh.visible_instance_count = 0
	_things.add(&"stump", foot_at())
	_things.add(&"book_gold" if Recipes.is_full() else &"book", foot_at() + Vector3(0.0, ON_STUMP, 0.05))


func foot_at() -> Vector3:
	return Vector3(start.x + PLACE.x, 0.0, start.y + PLACE.y)
