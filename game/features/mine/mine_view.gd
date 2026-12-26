class_name MineView
extends Node3D
## What only the mine has: rails with their carts, webs, and the light of a crystal bat that is about to dive.

const ART := "res://assets/art/mine/"
const SEEN := 34.0  # metres from the hero
const MOST_RAILS := 220
const MOST_CARTS := 8
const MOST_POSTS := 24
const WEB_SHINES := 0.35
const GLOW := 0.5  # how clear the light on the floor is
const DANGER := 0.6
const BOUNCE := 0.07  # metres

var _floor: FloorBatch
var _light: FloorBatch
var _standing: SpriteBatch


func _init() -> void:
	var flat: Dictionary = {}
	for file: String in ["rail", "rail_hot", "web", "glow", "danger"]:
		flat[StringName(file)] = load(ART + file + ".png")
	var sheet := SpriteSheet.new(flat)
	_floor = FloorBatch.new(sheet, MOST_RAILS + Webs.MOST)
	_light = FloorBatch.new(sheet, MOST_RAILS + 40, 1)
	add_child(_floor)
	add_child(_light)
	var pictures: Dictionary = {}
	for file: String in ["cart_left", "cart_right", "cart_up", "cart_down", "rail_post"]:
		pictures[StringName(file)] = load(ART + file + ".png")
	_standing = SpriteBatch.new(SpriteSheet.new(pictures), MOST_CARTS + MOST_POSTS)
	_standing.never_hide()
	add_child(_standing)


## carts: null where there are none. between: how far we are to the next tick, 0 to 1.
func show_mine(carts: Carts, horde: Horde, kinds: Array[EnemyKind], hero: Vector2, between: float) -> void:
	_floor.clear()
	_light.clear()
	_standing.multimesh.visible_instance_count = 0
	if carts == null:
		return
	for line: Rails.Line in carts.lines:
		if line.distance_to(hero) < SEEN:
			_show_line(line, carts.heat(line), hero)
	for cart: Carts.Cart in carts.all:
		if cart.age >= 0.0 and _standing.multimesh.visible_instance_count < MOST_CARTS + MOST_POSTS:
			_show_cart(cart, between)
	for web: Webs.Web in horde.webs.all:
		var there := smoothstep(0.0, 0.2, web.age) * (1.0 - smoothstep(Webs.SECONDS, Webs.SECONDS + Webs.GOES, web.age))
		var pull := Vector2(sin(web.torn * 40.0) * 0.05, 0.0) if web.torn > 0.0 and horde.webs.holds_hero else Vector2.ZERO
		_floor.lay(&"web", web.place + pull, 0.03, WEB_SHINES, there, web.place.x)
	for mole: Burrows.Mole in horde.burrows.all:
		if mole.shakes > 0.0:
			_light.lay(&"danger", mole.place, 0.03, 1.0, DANGER * smoothstep(0.0, 0.25, mole.shakes))
	for i: int in horde.count:
		var kind := kinds[horde.kind[i]]
		if horde.mood[i] == Flight.READY and kind.ready_seconds > 0.6 and kind.flies():
			var place := Vector2(lerpf(horde.old_x[i], horde.x[i], between), lerpf(horde.old_z[i], horde.z[i], between))
			_light.lay(&"glow", place, 0.05, 1.0, GLOW * smoothstep(kind.ready_seconds, kind.ready_seconds - 0.3, horde.timer[i]))


func _show_line(line: Rails.Line, heat: float, hero: Vector2) -> void:
	var turn := PI / 2.0 if line.goes_down else 0.0
	var blink := heat * (0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.025))
	for step: int in roundi(line.length()) + 1:
		var place := line.from + line.way() * step
		if place.distance_to(hero) > SEEN:
			continue
		_floor.lay(&"rail", place, 0.015, 0.0, 1.0, turn)
		if heat > 0.0:
			_light.lay(&"rail_hot", place, 0.04, 1.0, blink, turn)
	var beside := Vector2(0.8, 0.0) if line.goes_down else Vector2(0.0, 0.85)
	for end: Vector2 in [line.from, line.to]:
		var edge := end + (line.way() * 0.45 if end == line.to else -line.way() * 0.45)
		for side: Vector2 in [-beside, beside]:
			if _standing.multimesh.visible_instance_count < MOST_POSTS:
				_standing.add(&"rail_post", Vector3(edge.x + side.x, 0.0, edge.y + side.y))


func _show_cart(cart: Carts.Cart, between: float) -> void:
	var place := cart.place() + cart.way() * (between - 1.0) * Carts.SPEED * Horde.TICK
	var picture := &"cart_right" if cart.way().x > 0.5 else &"cart_left" if cart.way().x < -0.5 \
		else &"cart_down" if cart.way().y > 0.5 else &"cart_up"
	_standing.add(picture, Vector3(place.x, BOUNCE * float(int(cart.age * 22.0) % 2), place.y + 0.35))
