class_name Webs
extends RefCounted
## What the spiders of the mine leave behind. A web slows the hero down, until it tears.

const RADIUS := 1.15  # metres
const SECONDS := 14.0
const TEARS_AFTER := 0.8  # seconds with the hero in it
const GOES := 0.4  # seconds to fade away
const SLOW := 0.5  # times the hero's speed
const APART := 1.7  # metres
const MOST := 24

class Web:
	var place: Vector2
	var age: float = 0.0
	var torn: float = 0.0  ## seconds the hero was in it

var all: Array[Web] = []
var holds_hero: bool = false


func clear() -> void:
	all.clear()
	holds_hero = false


## Returns whether there was room for it.
func lay(place: Vector2) -> bool:
	for web: Web in all:
		if web.place.distance_to(place) < APART:
			return false
	if all.size() >= MOST:
		all.pop_front()
	var web := Web.new()
	web.place = place
	all.append(web)
	return true


## Call it every horde tick.
func tick(hero: Vector2) -> void:
	holds_hero = false
	if all.is_empty():
		return
	for web: Web in all:
		web.age += Horde.TICK
		if web.age < SECONDS and web.place.distance_to(hero) < RADIUS:
			holds_hero = true
			web.torn += Horde.TICK
			if web.torn >= TEARS_AFTER:
				web.age = SECONDS
	all = all.filter(func(web: Web) -> bool: return web.age < SECONDS + GOES)


## How fast the hero can walk now, as a part of the usual speed.
func hero_part() -> float:
	return SLOW if holds_hero else 1.0
