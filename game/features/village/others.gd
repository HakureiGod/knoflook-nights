class_name Others
extends Node3D
## The other players in the village: they walk where the server says, with their own hat and colour. And the bubbles of
## everybody, yours too.

const MOST := 16  # players, with you
const CATCH_UP := 0.32  # seconds to where they are; a little more than the time between two messages
const JUMP := 6.0  # metres; further than that they are simply there
const STEP := 0.3  # seconds
const STEP_HEIGHT := 0.14
const IN_FRONT := 0.45  # metres
const BUBBLE_HEIGHT := 1.75  # metres above the feet
const OVER_NAME := 0.45  # metres; there is a name in between
const BUBBLE_POPS := 0.18  # seconds to come up
const BUBBLE_BOB := 0.06
const REACH := 0.075  # of the screen's height: how far beside somebody you can tap
const MIDDLE := 0.7  # metres above the feet


class Other:
	var guest: VillageLine.Guest
	var who: Characters.Character
	var place: Vector2
	var goal: Vector2
	var speed: float = 0.0
	var walked: float = 0.0  # seconds
	var is_left: bool = true
	var batch: SpriteBatch


class Bubble:
	var emote: int
	var age: float = 0.0


var all: Dictionary[int, Other] = {}
var own: Bubble  ## what you show now

var _bubbles: Dictionary[Object, Bubble] = {}  # of others and of villagers
var _batch: SpriteBatch
var _seconds: float = 0.0


func _init() -> void:
	var pictures: Dictionary = {}
	for bubble: StringName in Emotes.BUBBLES:
		pictures[bubble] = load(VisitorView.ART + bubble + ".png")
	_batch = SpriteBatch.new(SpriteSheet.new(pictures), MOST + Characters.all.size() + 1)
	_batch.let_glow(1.0)
	_batch.bring_forward(VisitorView.IN_FRONT)
	add_child(_batch)
	hide()


func begin() -> void:
	clear()
	show()


func clear() -> void:
	for number: int in all.keys():
		leave(number)
	_bubbles.clear()
	own = null
	hide()


func come(guest: VillageLine.Guest) -> void:
	var other := Other.new()
	other.guest = guest
	other.who = Wardrobe.who_in(guest.look)
	other.place = guest.place
	other.goal = guest.place
	other.batch = SpriteBatch.new(SpriteSheet.new(Hero.pictures_in(other.who, Wardrobe.outfit_in(guest.look))), 1)
	other.batch.let_glow(0.6)
	other.batch.bring_forward(IN_FRONT)
	add_child(other.batch)
	all[guest.number] = other


func leave(number: int) -> void:
	var other: Other = all.get(number)
	if other != null:
		_bubbles.erase(other)
		other.batch.queue_free()
		all.erase(number)


func show_emote(number: int, emote: int) -> void:
	if all.has(number) and emote >= 0 and emote < Emotes.BUBBLES.size():
		show_bubble(all[number], emote)


## whose: one of the others, or a villager.
func show_bubble(whose: Object, emote: int) -> void:
	_bubbles[whose] = _make_bubble(emote)


func show_own(emote: int) -> void:
	own = _make_bubble(emote)


static func _make_bubble(emote: int) -> Bubble:
	var bubble := Bubble.new()
	bubble.emote = emote
	return bubble


## Call it once a frame.
func show_others(hero: Vector2, delta: float) -> void:
	if not visible:
		return
	_seconds += delta
	_batch.multimesh.visible_instance_count = 0
	if own != null and not _grows_older(own, delta):
		own = null
	if own != null:
		_show_bubble(own, hero, BUBBLE_HEIGHT)
	for whose: Object in _bubbles.keys():
		if _grows_older(_bubbles[whose], delta):
			_show_bubble(_bubbles[whose], whose.get("place"), BUBBLE_HEIGHT + (OVER_NAME if whose is Other else 0.0))
		else:
			_bubbles.erase(whose)
	for other: Other in all.values():
		other.batch.visible = not Account.is_hidden(other.guest.id)
		_walk(other, delta)
		_draw_other(other)


static func _grows_older(bubble: Bubble, delta: float) -> bool:
	bubble.age += delta
	return bubble.age < Emotes.seconds_of(bubble.emote)


func _show_bubble(bubble: Bubble, place: Vector2, above: float) -> void:
	var up := minf(bubble.age / BUBBLE_POPS, 1.0)
	var height := above - 0.5 * (1.0 - up) + BUBBLE_BOB * sin(bubble.age * 5.0)
	_batch.add(Emotes.BUBBLES[bubble.emote], Vector3(place.x, height, place.y))


func _walk(other: Other, delta: float) -> void:
	if other.guest.place != other.goal:
		other.goal = other.guest.place
		var way := other.place.distance_to(other.goal)
		other.speed = way / CATCH_UP
		if way > JUMP:
			other.place = other.goal
	if other.place == other.goal:
		other.walked = 0.0
		return
	other.walked += delta
	if absf(other.goal.x - other.place.x) > 0.05:
		other.is_left = other.goal.x < other.place.x
	other.place = other.place.move_toward(other.goal, other.speed * delta)


func _draw_other(other: Other) -> void:
	var hop := absf(sin(other.walked / STEP * PI)) * STEP_HEIGHT
	if other.who.floats:
		hop = other.who.hover(_seconds)
	elif other.who.frames > 0:
		hop = 0.0
	var bubble: Bubble = _bubbles.get(other)
	if bubble != null and bubble.emote == Emotes.DANCE and other.walked == 0.0:
		hop += Emotes.hop(bubble.age)
		other.is_left = Emotes.looks_left(bubble.age)
	other.batch.multimesh.visible_instance_count = 0
	other.batch.add(Hero.picture_of(other.who, other.is_left, other.walked > 0.0, _seconds), Vector3(other.place.x, hop, other.place.y))


## Whoever is there on the screen, or null. at: in pixels of the camera's picture.
func find_at(at: Vector2, camera: Camera3D, height: float) -> Other:
	var found: Other = null
	var nearest := height * REACH
	for other: Other in all.values():
		if Account.is_hidden(other.guest.id):
			continue
		var away := camera.unproject_position(Vector3(other.place.x, MIDDLE, other.place.y)).distance_to(at)
		if away < nearest:
			nearest = away
			found = other
	return found
