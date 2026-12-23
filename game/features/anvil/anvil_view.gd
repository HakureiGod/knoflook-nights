class_name AnvilView
extends SpriteBatch
## The Anvil the boss leaves behind. It drops from the sky and stays until the end of the night.

const DROP_SECONDS := 0.35
const IN_FRONT := 2.5  # metres; a tree must not hide it, but it must not hide the hero either
const DROP_HEIGHT := 9.0

var place := Vector2.INF  ## INF while there is none

var _age: float = 0.0
var _sounds: Sounds


func _init(sounds: Sounds) -> void:
	super(SpriteSheet.new({&"anvil": load("res://assets/art/boss/anvil.png")}), 1)
	let_glow(0.7)
	_sounds = sounds


func put(new_place: Vector2) -> void:
	place = new_place
	_age = -0.5  # first the boss falls


func clear() -> void:
	place = Vector2.INF
	multimesh.visible_instance_count = 0


func is_there() -> bool:
	return place != Vector2.INF


## Comes to the front, but stays just behind a hero who stands before it.
func make_way(hero: Vector2) -> void:
	var behind := hero.y + Hero.FORWARD - place.y
	bring_forward(clampf(behind - 0.1, 0.0, IN_FRONT) if place.distance_to(hero) < IN_FRONT and hero.y >= place.y else IN_FRONT)


func has_landed() -> bool:
	return is_there() and _age >= DROP_SECONDS


func _process(delta: float) -> void:
	if not is_there() or _age >= DROP_SECONDS:
		return
	_age += delta
	if _age < 0.0:
		return
	multimesh.visible_instance_count = 0
	var part := minf(1.0, _age / DROP_SECONDS)
	add(&"anvil", Vector3(place.x, (1.0 - part * part) * DROP_HEIGHT, place.y))
	if part == 1.0:
		_sounds.play(&"thud", 0.8)
		_sounds.play(&"block", 0.6)
		_sounds.buzz(60)
