extends TestCase
## The mini-boss of the dungeon: its souls, how it sinks and comes up, and that it can be beaten.

const HERO := Vector2(20.0, 20.0)

var _kinds := EnemyKind.load_all()


func _open_field() -> GroundMap:
	var rows: Array = []
	rows.resize(40)
	rows.fill(".".repeat(40))
	return GroundMap.from_rows(rows)


func _fight(horde: Horde, map: GroundMap, away: Vector2) -> Gravekeeper:
	horde.clear()
	horde.is_indoors = true
	var keeper := Gravekeeper.new(EnemyKind.find(_kinds, &"gravekeeper"), map)
	keeper.most_health = 1000
	horde.add_at(keeper.kind, 1000, HERO + away, Vector2.ZERO)
	return keeper


func test_souls_warn_first_and_leave_gaps() -> void:
	var map := _open_field()
	var horde := Horde.new(_kinds, map, 7)
	var keeper := _fight(horde, map, Vector2(0.0, -4.0))
	var first_hit := -1
	var lit_at := -1
	for tick: int in 30 * 5:
		horde.tick(HERO, Vector2.ZERO)
		var damage := keeper.tick(horde, HERO)
		if lit_at < 0 and not keeper.souls.is_empty():
			lit_at = tick
			check_equal(keeper.souls.size(), Gravekeeper.SOULS, "a ring")
			var middle := Vector2(horde.x[0], horde.z[0])
			var gap := keeper.souls[0].way.angle_to(keeper.souls[1].way) * 3.0
			check(gap > Gravekeeper.SOUL_REACH * 2.0 + 0.4, "room to slip through at three metres: %.2f" % gap)
			check(middle.distance_to(keeper.souls[0].place) < 2.0, "round it")
		if damage > 0 and first_hit < 0:
			first_hit = tick
	check(first_hit - lit_at > 30, "more than a second to see it coming")
	check(first_hit > 0, "whoever stands still is hit")


func test_it_sinks_and_comes_up_where_the_spot_is() -> void:
	var map := _open_field()
	var horde := Horde.new(_kinds, map, 7)
	var keeper := _fight(horde, map, Vector2(0.0, -5.0))
	keeper._attacks = 1
	keeper._rest = 0.0
	horde.health[0] = 700
	var was_away := false
	var hero := HERO
	var hits := 0
	for tick: int in 30 * 4:
		horde.tick(hero, Vector2.ZERO)
		hits += int(keeper.tick(horde, hero) > 0)
		if keeper.is_away():
			was_away = true
			check_equal(horde.count, 0, "nobody can hit it in the floor")
			check(absf(keeper.health_part(horde) - 0.7) < 0.01, "the bar stays")
			if keeper._since > Gravekeeper.HUNT_SECONDS:
				hero.x += Hero.SPEED * Horde.TICK
	check(was_away, "it sank")
	check(keeper.find(horde) >= 0 and horde.health[0] == 700, "it's back, as hurt as before")
	check_equal(hits, 0, "whoever walks on once the spot stops is safe")
	check(keeper.roots.is_empty() and keeper.sunk == 0.0, "all is done")


func test_walls_stop_souls() -> void:
	var map := GroundMap.from_file("res://data/places/greenwood.json") as EndlessMap
	map.begin(3)
	var room := DungeonRoom.new(Vector2i.ZERO, [Vector2i(9, 5)] as Array[Vector2i])
	map.indoors = room
	var horde := Horde.new(_kinds, map, 7)
	var keeper := _fight(horde, map, Vector2.ZERO)
	var pillar := Vector2(room.area.position) + Vector2(9.5, 5.5)
	keeper._light(pillar + Vector2(0.0, 3.0), -PI / 2.0, 1, 0.0)
	for tick: int in 60:
		keeper._move_souls()
	check(keeper.souls.is_empty(), "a pillar stops it")
