class_name TestTools
extends RefCounted
## What the test screen can do with a night. Only for trying things out, so it may reach into everything of the field.
## A night in which one of these helped is never your best.

const WEAPONS := &"Weapons"
const CHARMS := &"Charms"
const ENEMIES := &"Enemies"
const WORLD := &"World"
const NIGHT := &"Night"
const TABS: Array[StringName] = [WEAPONS, CHARMS, ENEMIES, WORLD, NIGHT]
const LEVEL_WAYS: Array[String] = ["+1 level", "Highest", "Take away"]
const CROWDS: Array[int] = [1, 5, 20]
const GOLD := 500
const PRIZES: Array[Array] = [[1, "greenwood.1", 30], [2, "rush.1", 20], [3, "mine.1", 15], [7, "marsh.1", 10], [42, "greenwood.1", 3]]
const AWAY := Vector2(2.2, 3.4)  # metres from the hero, for what comes on the ground
const ART := "res://assets/art/"
const NAMES: Dictionary[StringName, String] = {&"slime_blue": "Blue Slime", &"slime_green": "Green Slime",
	&"rock_small": "Small Rock", &"bat_diver": "Diving Bat", &"treant_small": "Small Treant",
	&"treant_asleep": "Asleep Treant", &"nightmare_small": "Small Nightmare", &"giant_bat": "Echowing",
	&"giant_toad": "Grumblewart", &"gravekeeper": "Grave-keeper"}

var never_hurt: bool = false  ## for this night

var _field: TestField
var _prizes_tried: int = 0
var _ways: Dictionary[StringName, int] = {}
var _luck := RandomNumberGenerator.new()


func _init(field: TestField) -> void:
	_field = field
	_luck.randomize()


## What a tap on something of this tab can do, to choose from. None: there is only one thing.
func ways(tab: StringName) -> Array[String]:
	var found: Array[String] = []
	if tab == WEAPONS or tab == CHARMS:
		found.assign(LEVEL_WAYS)
	elif tab == ENEMIES:
		found.assign(CROWDS.map(func(number: int) -> String: return "%d at once" % number))
	return found


func way_of(tab: StringName) -> int:
	return _ways.get(tab, 0)


func use_way(tab: StringName, way: int) -> void:
	_ways[tab] = way


func items(tab: StringName) -> Array[TestItem]:
	match tab:
		WEAPONS:
			return _weapons()
		CHARMS:
			return _charms()
		ENEMIES:
			return _enemies()
		WORLD:
			return _world()
	return _night()


func _weapons() -> Array[TestItem]:
	var found: Array[TestItem] = []
	for kind: WeaponKind in WeaponKind.load_all():
		found.append(_level_item(kind.id, kind.name, kind.most_levels(), WEAPONS))
	found.append(_make("Take all away", "", func() -> void: _take_all(WeaponKind.load_all().map(
		func(kind: WeaponKind) -> StringName: return kind.id))))
	return found


func _charms() -> Array[TestItem]:
	var found: Array[TestItem] = []
	var build := _build()
	for charm: Dictionary in build._charms:
		found.append(_level_item(StringName(charm.id), charm.name, Build.MOST_CHARM_LEVEL, CHARMS))
	for treasure: Dictionary in build._treasures:
		found.append(_level_item(StringName(treasure.id), treasure.name, 1, CHARMS))
	found.append(_make("Take all away", "", func() -> void: _take_all(build.charm_ids())))
	return found


func _level_item(id: StringName, called: String, most: int, tab: StringName) -> TestItem:
	return _make(called, "icons/" + id, func() -> String:
		var before := _build().level_of(id)
		var level: int = [mini(most, before + 1), most, 0][way_of(tab)]
		_build().set_level(id, level)
		_changed()
		return "%s: level %d of %d" % [called, level, most] if level > 0 else "%s: gone" % called
	).with_badge(func() -> String: return str(_build().level_of(id)) if _build().level_of(id) > 0 else "")


func _take_all(ids: Array) -> void:
	for id: StringName in ids:
		_build().set_level(id, 0)
	_changed()


func _changed() -> void:
	_help()
	_field._level_up.build_changed.emit()


func _enemies() -> Array[TestItem]:
	var found: Array[TestItem] = []
	if _field._waves == null or BossRush.now != null:
		return found
	if _field._is_inside:
		if _field._dungeon.fight.state <= DungeonFight.FIGHTING:
			found.append(_make("To the Grave-keeper", "", _skip_to_boss).closing().golden())
		return found
	var kinds := EnemyKind.load_all()
	for number: int in kinds.size():
		if kinds[number].is_boss:
			found.append(_make(_name_of(kinds[number]), "enemies/" + kinds[number].pictures[0], _call_boss.bind(number)).closing().golden())
	for number: int in kinds.size():
		var kind := kinds[number]
		if kind.is_boss or kind.stands() or kind.id == &"treant_asleep":
			continue
		found.append(_make(_name_of(kind), "enemies/" + kind.pictures[0], _send.bind(number, _name_of(kind))))
	if _field._grove != null:
		found.append(_make(NAMES[&"treant_asleep"], "enemies/treant_asleep", func() -> void:
			_help()
			_field._grove.send(_field._horde, _field._hero.place, _field._hero.heading, _field._waves, true)))
	var flocks := _field._waves.flocks
	found.append(_make("Flock flies over", "", flocks.call_flock.bind(false)).closing())
	found.append(_make("Flock stays", "", flocks.call_flock.bind(true)).closing())
	for moment: StringName in [&"ring", &"wall"]:
		found.append(_make("Ring round you" if moment == &"ring" else "Wall of them", "", func() -> void:
			_help()
			_field._waves.begin_moment(moment, 16, _field._horde, _field._hero.place)).closing())
	if _field._carts != null:
		found.append(_make("Mine cart", "", _send_cart).closing())
	found.append(_make("Kill all", "", _kill_all).closing())
	return found


func _name_of(kind: EnemyKind) -> String:
	return NAMES.get(kind.id, String(kind.id).capitalize())


func _send(number: int, called: String) -> String:
	_help()
	var many := CROWDS[way_of(ENEMIES)]
	for turn: int in many:
		_field._waves.send(number, _field._horde, _field._hero.place, _field._hero.heading)
	return "%s: %d on the way" % [called, many]


func _call_boss(number: int) -> void:
	_help()
	if _field._boss == null and _field._boss_due < 0:
		_field._waves.boss_due.emit(number)


func _skip_to_boss() -> void:
	_help()
	_field._horde.clear()
	_field._dungeon.fight.skip_to_boss()


func _send_cart() -> void:
	_help()
	var here := _field._hero.place
	var near: Rails.Line = null
	for line: Rails.Line in _field._carts.lines:
		if near == null or line.distance_to(here) < near.distance_to(here):
			near = line
	if near != null:
		_field._carts.send(near)


func _kill_all() -> void:
	_help()
	var horde := _field._horde
	for i: int in range(horde.count - 1, -1, -1):
		if i < horde.count and not horde.stands(i):
			horde.kill(i, _field._hero.place)


func _world() -> Array[TestItem]:
	var found: Array[TestItem] = []
	if _field._waves == null:
		return found
	for kind: StringName in [Finds.FOOD, Finds.MAGNET, Finds.BOMB]:
		found.append(_make(String(kind).capitalize(), "finds/" + kind, _drop.bind(kind)))
	for weapon: WeaponKind in Hidden.in_place(_field._place):
		found.append(_make(weapon.name, "icons/" + weapon.id, _drop.bind(weapon.id)))
	for upgrades: int in [1, 3, 5]:
		found.append(_make("Chest with %d" % upgrades, "chests/golden_chest" if upgrades == 5 else "chests/chest", func() -> void:
			_help()
			_field._chests.drop(_beside(), upgrades)))
	found.append(_make("%d gold" % GOLD, "icons/gold", func() -> void:
		_help()
		_field._earn(GOLD)))
	if _field._is_inside:
		return found
	found.append(_make("Shrine", "spots/shrine", func() -> void:
		_help()
		_field._spots.put(Spots.SHRINE, _open_place())))
	found.append(_make("Campfire", "spots/fire_low_0", func() -> void:
		_help()
		_field._spots.put(Spots.CAMPFIRE, _open_place())))
	for power: Spots.Power in _field._spots._powers:
		found.append(_make("Power: " + power.id, power.icon, func() -> void:
			_help()
			_field._spots.give(power, _field._hero.place)).closing())
	for kind: Visitors.Kind in _field._visitors.kinds:
		found.append(_make(String(kind.id).capitalize(), "visitors/" + ("merchant_cap" if kind.id == Visitors.MERCHANT else String(kind.id)),
			_invite.bind(kind.id)).closing())
	if _field._wisps != null:
		for is_trap: bool in [false, true]:
			found.append(_make("Wisp: a trap" if is_trap else "Wisp: treasure", "effects/wisp", func() -> void:
				_help()
				_field._wisps.call_one(_field._hero.place, is_trap)).closing())
	if not _field._map.is_underground():
		for number: int in _field._dungeon.looks.size():
			found.append(_make("Dungeon: %s" % _field._dungeon.looks[number].id, "dungeon/banner_%d" % _field._dungeon.looks[number].banner, _call_dungeon.bind(number)))
	return found


func _drop(what: StringName) -> String:
	_help()
	_field._finds.drop(what, _beside())
	return "It lies close to you"


## Close by, but not on top of what came before.
func _beside() -> Vector2:
	return _field._map.nearest_walkable(_field._hero.place + Vector2.from_angle(_luck.randf() * TAU) * _luck.randf_range(AWAY.x, AWAY.y))


func _open_place() -> Vector2:
	return _field._map.open_place(_field._hero.place, 4.0, 6.0, _luck)


func _invite(kind: StringName) -> void:
	if not _field._is_free():
		return
	_help()
	_field._visitors.invite(_field._hero.place, _field._map, kind)


func _call_dungeon(look: int) -> String:
	if _field._crossing > 0.0:
		return "Not now"
	_help()
	if _field._dungeon.is_there():
		_field._use_dungeon()  # another one
		_field._map.build(Rect2i(), Rect2i())
	var dungeon := _field._dungeon
	dungeon.look = dungeon.looks[look]
	_field._layout.forget(Layout.DUNGEON)
	var here := _field._hero.place
	if dungeon.look_for_place(here, Vector2(12.0, 20.0), 200) or dungeon.look_for_place(here, Vector2(20.0, 40.0), 400):
		return "The dungeon is close: follow the arrow"
	return "No room for a dungeon here"


func _night() -> Array[TestItem]:
	var found: Array[TestItem] = []
	if _field._waves != null:
		for minutes: int in [1, 5]:
			found.append(_make("+%d min" % minutes, "", func() -> void:
				_help()
				_field._waves.seconds += 60.0 * minutes))
			found[-1].badge = func() -> String: return Night.clock(_field._waves.seconds) if minutes == 1 else ""
		found.append(_make("To the last boss", "", _go_to_dawn).closing())
		for levels: int in [1, 5]:
			found.append(_make("+%d level%s" % [levels, "s" if levels > 1 else ""], "", _gain.bind(levels)).closing())
		found.append(_make("Full health", "", func() -> void:
			_help()
			_field._health.left = _field._health.most))
		found.append(_make("Almost no health", "", func() -> void:
			_help()
			_field._health.left = maxi(1, _field._health.most / 5)))
		found.append(_make("Never hurt", "", func() -> void:
			_help()
			never_hurt = not never_hurt).with_badge(func() -> String: return "on" if never_hurt else ""))
	found.append(_make("Daylight", "", func() -> void: _field._is_day = not _field._is_day).with_badge(
		func() -> String: return "on" if _field._is_day else ""))
	found.append(_make("No sound", "", func() -> void: _field._sounds.is_on = not _field._sounds.is_on).with_badge(
		func() -> String: return "on" if not _field._sounds.is_on else ""))
	found.append(_make("Numbers", "", func() -> void: _field._stats_label.visible = not _field._stats_label.visible).with_badge(
		func() -> String: return "on" if _field._stats_label.visible else ""))
	found.append(_make("Prize letter", "", _bring_prize))
	found.append(_make("Friend's gift", "", _bring_gift))
	found.append(_make("Measure speed", "", _field._measure.start).closing())
	found.append(_make("New night", "", _field._begin_night).closing())
	found.append(_make("To the campfire", "", _field._leave).closing())
	return found


## As if a friend gave you a petal.
func _bring_gift() -> String:
	_prizes_tried += 1
	Mail.unpack([{"day": Daily.date(), "id": "test%d" % (int(Time.get_unix_time_from_system() * 10.0) + _prizes_tried), "name": "Test Clove", "look": "nora//", "petals": 1}])
	return "Look in your mail at the fire"


## The next one, as if a week was over.
func _bring_prize() -> String:
	var prize: Array = PRIZES[_prizes_tried % PRIZES.size()]
	_prizes_tried += 1
	Mail.bring([{"week": -int(Time.get_unix_time_from_system() * 10.0) - _prizes_tried, "list": prize[1], "place": prize[0], "petals": prize[2]}])
	return "%s place: look in your mail at the fire" % Ranks.ordinal(prize[0])


## Straight to the last fight, past everything before it.
func _go_to_dawn() -> void:
	var waves := _field._waves
	if _field._is_dawn or BossRush.now != null or waves.bosses.is_empty():
		return
	_help()
	for boss: Waves.BossTime in waves.bosses.slice(0, -1):
		boss.is_called = true
	waves.seconds = maxf(waves.seconds, waves.bosses[-1].at)


func _gain(levels: int) -> void:
	_help()
	var build := _build()
	var cloves := build.needed() - build.gathered
	for more: int in range(1, levels):
		build.level += more
		cloves += build.needed()
		build.level -= more
	_field._gather(ceili(cloves / build.boost(&"cloves")))


func _build() -> Build:
	return _field._level_up.build


## From now on this night doesn't count.
func _help() -> void:
	_field._is_test_night = true


func _make(called: String, picture: String, does: Callable) -> TestItem:
	return TestItem.new(called, load(ART + picture + ".png") if picture != "" else null, does)
