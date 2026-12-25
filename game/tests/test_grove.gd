extends TestCase
## The small Treants late in the night.

const HERO := Vector2(40.0, 40.0)

var _kinds := EnemyKind.load_all()
var _awake := EnemyKind.find(_kinds, Grove.AWAKE)
var _asleep := EnemyKind.find(_kinds, Grove.ASLEEP)


func _field() -> GroundMap:
	var rows: Array = []
	rows.resize(80)
	rows.fill(".".repeat(80))
	return GroundMap.from_rows(rows)


func _set_up(asleep: float) -> Array:
	var map := _field()
	var horde := Horde.new(_kinds, map, 7)
	horde.clear()
	var waves := Waves.from_file("res://data/waves/greenwood.json", _kinds)
	waves.seconds = 600.0
	var data: Dictionary = waves.treants.duplicate()
	data.asleep = asleep
	return [horde, waves, Grove.new(data, _kinds, map, 3)]


func _count(horde: Horde, kind: int) -> int:
	return horde.kind.slice(0, horde.count).count(kind)


func test_late_in_the_night_and_never_more_than_three() -> void:
	var set_up := _set_up(0.5)
	var horde: Horde = set_up[0]
	var waves: Waves = set_up[1]
	var grove: Grove = set_up[2]
	waves.seconds = 490.0
	var most := 0
	var seen := 0
	for tick: int in 30 * 100:
		waves.seconds += Horde.TICK
		grove.tick(horde, HERO, Vector2.RIGHT, waves)
		var here := _count(horde, _awake) + _count(horde, _asleep)
		if waves.seconds < 500.0:
			check_equal(here, 0, "not before its time")
		most = maxi(most, here)
		seen += int(here > 0)
	check_equal(most, 3, "three at once")
	check(seen > 2000, "they do come")


func test_a_sleeping_one_waits_and_wakes() -> void:
	var set_up := _set_up(1.0)
	var horde: Horde = set_up[0]
	var waves: Waves = set_up[1]
	var grove: Grove = set_up[2]
	grove.tick(horde, HERO, Vector2.RIGHT, waves)
	check_equal(_count(horde, _asleep), 1, "it stands there")
	check_equal(horde.standing, 1, "and counts as a thing")
	var place := Vector2(horde.x[0], horde.z[0])
	check(not horde.is_seen(place, HERO), "it doesn't pop up in sight")
	for tick: int in 60:
		horde.tick(HERO, Vector2.ZERO)
		grove.tick(horde, HERO, Vector2.ZERO, waves, false)
	check(place.distance_to(Vector2(horde.x[0], horde.z[0])) < 0.01, "it stays there")
	check_equal(horde.touch_damage(place), 0, "asleep it does no harm")
	grove.tick(horde, place + Vector2(3.0, 0.0), Vector2.ZERO, waves, false)
	check_equal(horde.kind[0], _awake, "it wakes up")
	check_equal(horde.standing, 0, "now it's an enemy")
	check_equal(horde.health[0], roundi(waves.health_of(_awake)), "with all its health")


func test_a_hit_wakes_it() -> void:
	var set_up := _set_up(1.0)
	var horde: Horde = set_up[0]
	var waves: Waves = set_up[1]
	var grove: Grove = set_up[2]
	grove.tick(horde, HERO, Vector2.RIGHT, waves)
	horde.wound(0, HERO, 50)
	grove.tick(horde, HERO, Vector2.ZERO, waves, false)
	check_equal(horde.kind[0], _awake, "awake")


func test_its_root_warns_and_can_be_dodged() -> void:
	for walks: bool in [false, true]:
		var set_up := _set_up(0.0)
		var horde: Horde = set_up[0]
		var waves: Waves = set_up[1]
		var grove: Grove = set_up[2]
		horde.add_at(_awake, 1000, HERO + Vector2(6.0, 0.0), Vector2.ZERO)
		horde.timer[0] = 0.0
		var hero := HERO
		var hits := 0
		var stood := false
		for tick: int in 45:
			var before := horde.x[0]
			horde.tick(hero, Vector2.ZERO)
			stood = stood or (tick > 2 and tick < 25 and horde.x[0] == before)
			hits += int(grove.tick(horde, hero, Vector2.ZERO, waves, false) > 0)
			if walks and tick > 12:
				hero.y += Hero.SPEED * Horde.TICK
		check(stood, "it stands still while it attacks")
		check_equal(hits > 0, not walks, "walking away helps, standing still doesn't")
