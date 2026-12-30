class_name LevelUp
extends Node
## Gathering cloves and the show at every new level, in three beats:
## build-up (slow motion, a ring of light), choice (the cards), release (the new strength lands).
##
## The show runs in real time while the game itself is slowed down or stands still.

## The hero has new strength: use the build's new numbers.
signal build_changed
## The game stands still now, or goes on again.
signal stopped
signal went_on

const SLOW := 0.3  # the game's speed during the build-up
const BUILD_UP_SECONDS := 0.55
const HOP_SECONDS := 0.4
const HOP_HEIGHT := 0.9  # metres
const SPEED_UP_SECONDS := 0.3
const PUSH := 2.5  # metres
const RELEASE_REACH := 4.0
const RELEASE_PUSH := 1.2
const BAR_LIGHT := Color(1.0, 0.95, 0.7)

enum Beat { NONE, BUILD_UP, CHOICE }

var build := Build.new()

var _beat := Beat.NONE
var _to_choose: int = 0
var _offered: Array[Build.Card] = []
var _show: Tween
var _cards: LevelCards
var _bar: ProgressBar
var _label: Label
var _hero: Hero
var _horde: Horde
var _sounds: Sounds
var _ring := LightRing.new()
var _pillar := LightPillar.new()
var _sparks := Sparks.new()
var _bar_fill: StyleBoxFlat
var _bar_colour: Color


func _init(cards: LevelCards, bar: ProgressBar, label: Label, sounds: Sounds) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cards = cards
	_bar = bar
	_label = label
	_sounds = sounds
	_cards.sounds = sounds
	_cards.chosen.connect(_release)
	_cards.swapped.connect(func() -> void:
		_offered = build.swap(_offered)
		_show_cards())
	_cards.skipped.connect(func() -> void:
		build.skips -= 1
		_skip())
	_cards.banished.connect(_banish)
	_bar_fill = _bar.get_theme_stylebox("fill").duplicate()
	_bar_colour = _bar_fill.bg_color
	_bar.add_theme_stylebox_override("fill", _bar_fill)


## The part of the show that takes place in the world.
func add_to_world(world: Node3D, hero: Hero, horde: Horde) -> void:
	_hero = hero
	_horde = horde
	world.add_child(_pillar)
	world.add_child(_ring)
	world.add_child(_sparks)
	_pillar.warm_up(hero.foot())
	_ring.warm_up(hero.foot())


## Draws the show and the cards once, where nobody can see it: the first time takes long. Then end_warm_up().
func warm_up() -> void:
	_ring.warm_up(_hero.foot())
	_pillar.warm_up(_hero.foot())
	_sparks.burst(_hero.foot())
	_cards.warm_up(build.offer())


func end_warm_up() -> void:
	if _beat != Beat.CHOICE:
		_cards.hide()


## Another scene must never start slowed down or standing still.
func _exit_tree() -> void:
	_stop_show()


## True while a level-up is going on: nobody can get hurt then.
func is_busy() -> bool:
	return _beat != Beat.NONE


func start_over(new_build: Build) -> void:
	_stop_show()
	_cards.hide()
	_to_choose = 0
	build = new_build
	build_changed.emit()
	_show_bar()


func gather(worth: int) -> void:
	_to_choose += build.gather(worth)
	_sounds.play_clove(build.gathered / build.needed())
	if _to_choose > 0 and _beat == Beat.NONE:
		_begin_build_up()
	elif _beat == Beat.NONE:
		_show_bar()


## So many levels at once, for nothing. Only when nothing else is going on.
func give(levels: int) -> void:
	build.level += levels
	_to_choose += levels
	_begin_build_up()


## A tap skips the build-up.
func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if _beat == Beat.BUILD_UP and touch != null and touch.pressed:
		_begin_choice()


func _begin_build_up() -> void:
	_beat = Beat.BUILD_UP
	_label.text = "Level up!"
	_bar.value = 1.0
	_ring.start(_hero.foot(), LightRing.REACH)
	_pillar.start(_hero.foot())
	_sparks.burst(_hero.foot())
	_horde.push_back(_hero.place, LightRing.REACH, PUSH)
	_sounds.play(&"level_up")
	_sounds.buzz(30)
	_new_show()
	_show.tween_method(_set_speed, 1.0, SLOW, 0.12)
	_show.parallel().tween_method(_lift_hero, 0.0, 1.0, HOP_SECONDS)
	_show.parallel().tween_property(_bar_fill, "bg_color", BAR_LIGHT, 0.12)
	_show.parallel().tween_interval(BUILD_UP_SECONDS)
	_show.tween_callback(_begin_choice)


func _begin_choice() -> void:
	_stop_show()
	_beat = Beat.CHOICE
	_lift_hero(1.0)
	_show_bar()
	stand_still()
	_offer()


func _offer() -> void:
	_offered = build.offer()
	_show_cards()


func _show_cards() -> void:
	_cards.show_cards("Level %d" % (build.level - _to_choose + 1), _offered, build)


func _banish(id: StringName) -> void:
	var number := _offered.find_custom(func(card: Build.Card) -> bool: return card.id == id)
	var before := _offered.size()
	_offered = build.banish(id, _offered)
	_cards.put(number, _offered[number] if _offered.size() == before else null, build)


## A weapon to begin the night with. Only when nothing else is going on.
func offer_weapon() -> void:
	_beat = Beat.CHOICE
	_to_choose += 1  # it goes just like a level
	stand_still()
	_cards.show_cards("Second weapon", build.offer_weapons())


## What was under an X. Only when nothing else is going on.
func offer_gifts(number: int) -> void:
	_beat = Beat.CHOICE
	_to_choose += 1  # it goes just like a level
	stand_still()
	_cards.show_cards("Treasure!", build.offer_gifts(number))


## The chosen card has landed in the hero.
func _release(id: StringName) -> void:
	_to_choose -= 1
	build.choose(id)
	build_changed.emit()
	_show_bar()
	_sounds.play(&"power")
	_sounds.buzz(50)
	_next_or_go_on()


func _skip() -> void:
	_to_choose -= 1
	_next_or_go_on()


func _next_or_go_on() -> void:
	if _to_choose > 0:
		_offer()
		return
	go_on()


## Stops the game for a show.
func stand_still() -> void:
	get_tree().paused = true
	stopped.emit()


## Back into the game with room to breathe: a ring of light pushes everyone away, and time gets up to speed.
func go_on() -> void:
	_beat = Beat.NONE
	get_tree().paused = false
	_set_speed(SLOW)
	went_on.emit()
	_hero.flash()
	_ring.start(_hero.foot(), RELEASE_REACH)
	_sparks.burst(_hero.foot())
	_horde.push_back(_hero.place, RELEASE_REACH, RELEASE_PUSH)
	_new_show()
	_show.tween_method(_set_speed, SLOW, 1.0, SPEED_UP_SECONDS)


func _new_show() -> void:
	if _show != null:
		_show.kill()
	_show = create_tween().set_ignore_time_scale(true)


func _stop_show() -> void:
	if _show != null:
		_show.kill()
	_beat = Beat.NONE
	Engine.time_scale = 1.0
	_bar_fill.bg_color = _bar_colour
	if is_inside_tree():
		get_tree().paused = false


func _set_speed(speed: float) -> void:
	Engine.time_scale = speed


func _lift_hero(part: float) -> void:
	_hero.lift(4.0 * part * (1.0 - part) * HOP_HEIGHT)


func _show_bar() -> void:
	_bar.value = build.gathered / build.needed()
	_label.text = "Level %d" % build.level
