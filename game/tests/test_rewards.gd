extends TestCase
## What a night brings home: gold for every minute, and more for a hard one.

const FILE := "res://data/waves/greenwood.json"

var _kinds := EnemyKind.load_all()


func _begin() -> void:
	Memory.file = "user://test_rewards.cfg"
	Memory.wipe()


func _end() -> void:
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()


func test_every_full_minute_pays_once() -> void:
	var wages := Wages.new()
	check_equal(wages.due(59.9), 0, "not yet")
	check_equal(wages.due(60.0), Wages.GOLD, "the first minute")
	check_equal(wages.due(61.0), 0, "only once")
	check_equal(wages.due(185.0), Wages.GOLD * 2, "none is skipped")


func test_a_hard_night_is_harder_and_pays_more() -> void:
	var normal := Waves.from_file(FILE, _kinds)
	var hard := Waves.from_file(FILE, _kinds)
	hard.is_hard = true
	for minute: int in [0, 5, 11, 15]:
		normal.seconds = minute * 60.0
		hard.seconds = minute * 60.0
		check(hard.health_part() > normal.health_part(), "tougher in minute %d" % minute)
		check(hard.damage_part() > normal.damage_part(), "hits harder in minute %d" % minute)
		check(hard.speed_part() >= normal.speed_part() and hard.speed_part() * 2.0 < Hero.SPEED, "you can still get away in minute %d" % minute)
	var build := Build.new()
	build.gold_part = 1.5
	build.earn(10)
	check_equal(build.gold, 15, "half as much again")


func test_the_hard_night_comes_after_the_first_dawn() -> void:
	_begin()
	Memory.switch_hard()
	check(not Memory.can_be_hard() and not Memory.is_hard(), "not before it")
	Memory.hard = Memory.HARD_NEW
	Memory.keep_goals({&"dawn": 1}, [&"dawn"] as Array[StringName], 0)
	check(Memory.can_be_hard() and not Memory.is_hard(), "then it's there, but off")
	Memory.switch_hard()
	Memory.load_all()
	check(Memory.is_hard(), "it stays on")
	Memory.switch_hard()
	check(not Memory.is_hard(), "and off again")
	_end()


func test_the_menu_shows_the_switch_only_then() -> void:
	_begin()
	var menu := Menu.new()
	menu.show_hard()
	check(not menu._hard.visible, "a new player doesn't see it")
	Memory.counted[&"dawn"] = 1
	menu.show_hard()
	check(menu._hard.visible and menu._hard.text == Menu.HARD_NEW, "it's new")
	menu._hard.pressed.emit()
	check_equal(menu._hard.text, Menu.HARD_ON, "on")
	menu._hard.pressed.emit()
	check_equal(menu._hard.text, Menu.HARD_OFF, "off")
	menu.free()
	_end()


func test_a_night_remembers_that_it_was_hard() -> void:
	var night := Night.new()
	night.is_hard = true
	check(Night.from(night.to_dictionary()).is_hard, "after closing the app")
	check(not Night.from({"seconds": 10}).is_hard, "an old one wasn't")
