extends TestCase
## The boss of the Misty Marsh: its jumps, its waves, its tongue and its frogs.

const HERO := Vector2(20.0, 20.0)

var _kinds := EnemyKind.load_all()


func _open_field() -> GroundMap:
	var rows: Array = []
	rows.resize(40)
	rows.fill(".".repeat(40))
	return GroundMap.from_rows(rows)


func _fight(horde: Horde, map: GroundMap, hero: Vector2, health: int = 1000) -> GiantToad:
	horde.clear()
	var toad := GiantToad.new(EnemyKind.find(_kinds, &"giant_toad"), map, 3)
	toad.most_health = 1000
	toad.frog_kind = EnemyKind.find(_kinds, &"frog")
	horde.add_at(toad.kind, health, hero + Vector2(0.0, -4.0), Vector2.ZERO)
	return toad


func test_it_comes_in_the_marsh_and_the_nightmare_comes_last() -> void:
	var waves := Waves.from_file("res://data/waves/marsh.json", _kinds)
	check(waves.errors.is_empty(), "the file is right")
	check_equal(waves.bosses.map(func(boss: Waves.BossTime) -> StringName: return _kinds[boss.kind].id),
		[&"giant_toad", &"giant_toad", &"nightmare"], "who comes")
	var kind := _kinds[waves.bosses[0].kind]
	check(BossShow.LOOKS.has(kind.id), "it has its entrance")
	for picture: StringName in kind.pictures + kind.other_pictures + [kind.ready_picture, kind.dazed_picture]:
		check(ResourceLoader.exists(HordeView.ART + picture + ".png"), "%s exists" % picture)


func test_it_does_everything_and_warns_before_it_hurts() -> void:
	for health: int in [1000, 300]:
		var map := _open_field()
		var horde := Horde.new(_kinds, map, 7)
		var toad := _fight(horde, map, HERO, health)
		var states: Dictionary = {}
		var first_hit := -1
		var hero := HERO
		for tick: int in 30 * 60:
			if tick > 30 * 30 and toad._state == GiantToad.State.AIM and toad._since > GiantToad.AIMS - GiantToad.STRIP_STAYS:
				hero += (toad.strip_to - toad.strip_from).normalized().orthogonal() * 4.0 * Horde.TICK  # now its tongue misses
			horde.tick(hero, Vector2.ZERO)
			hero = toad.pull(hero, Horde.TICK)
			var damage := toad.tick(horde, hero)
			states[toad._state] = true
			check(toad.is_away() or toad.find(horde) >= 0, "it is somewhere")
			check_equal(toad.health_part(horde), health / 1000.0, "and keeps its health")
			if damage > 0 and first_hit < 0:
				first_hit = tick
		check_equal(states.size(), GiantToad.State.size() - int(health == 1000), "every attack comes by, the frogs only later")
		check(first_hit > (GiantToad.REST + 1.0) * 30, "the first hit comes after a warning (tick %d)" % first_hit)
		check((horde.kind.slice(0, horde.count).count(toad.frog_kind) > 0) == (health == 300), "frogs only when it is angry")
		check(horde.count <= GiantToad.MOST_FROGS + 1, "and not too many: %d" % horde.count)


func test_out_of_sight_nothing_can_hit_it() -> void:
	var map := _open_field()
	var horde := Horde.new(_kinds, map, 7)
	var toad := _fight(horde, map, HERO)
	toad._has_landed = true
	toad._go_to(GiantToad.State.DUCK)
	var seen_away := false
	for tick: int in 30 * 4:
		horde.tick(HERO, Vector2.ZERO)
		toad.tick(horde, HERO)
		if toad.is_away():
			seen_away = true
			check_equal(horde.count, 0, "nobody there")
			check(toad.shadow != Vector2.INF, "only its shadow")
	check(seen_away, "it went up")
	check_equal(toad.find(horde), 0, "and came down")
	check_equal(toad.shadow, Vector2.INF, "without its shadow")
	check_equal(toad.height, 0.0, "on the ground")


## Walks out of the red spot, and then to the nearest gap of every wave.
func test_you_can_get_away_from_every_landing() -> void:
	var map := _open_field()
	for luck: int in 8:
		var horde := Horde.new(_kinds, map, 7)
		var toad := _fight(horde, map, HERO)
		toad._luck.seed = luck
		toad._has_landed = true
		toad._go_to(GiantToad.State.DUCK)
		var hero := HERO
		var hits := 0
		var waves := 0
		for tick: int in 30 * 6:
			if toad._state == GiantToad.State.AIM:
				break
			if toad.is_away() and toad._since > GiantToad.HUNTS:
				hero += Vector2.RIGHT * 4.0 * Horde.TICK
			for wave: GiantToad.Wave in toad.waves:
				waves += 1
				var away := hero - wave.middle
				if wave.metres > away.length() + 0.4:
					continue
				var nearest := INF
				var goal := hero
				for number: int in GiantToad.GAPS:
					var gap := wave.middle + Vector2.from_angle(wave.gap + TAU * number / GiantToad.GAPS) * away.length()
					if gap.distance_to(hero) < nearest:
						nearest = gap.distance_to(hero)
						goal = gap
				hero = hero.move_toward(goal, 4.0 * Horde.TICK)
			horde.tick(hero, Vector2.ZERO)
			hits += int(toad.tick(horde, hero) > 0)
		check(waves > 0, "there was a wave")
		check_equal(hits, 0, "luck %d: not hit" % luck)


func _tongue(steps_aside: bool) -> Dictionary:
	var map := _open_field()
	var horde := Horde.new(_kinds, map, 7)
	var toad := _fight(horde, map, HERO)
	var place := HERO + Vector2(0.0, -4.0)
	toad._has_landed = true
	toad._attacks = 1
	toad._begin(horde, place, HERO, false)
	var hero := HERO
	var hits := 0
	for tick: int in 30 * 2:
		if steps_aside and toad._since >= GiantToad.AIMS - GiantToad.STRIP_STAYS:
			hero += Vector2.RIGHT * 4.0 * Horde.TICK if absf(hero.x - HERO.x) < 1.5 else Vector2.ZERO
		horde.tick(hero, Vector2.ZERO)
		hits += int(toad.tick(horde, hero) > 0)
		hero = toad.pull(hero, Horde.TICK)
		if toad.is_stuck() or toad._state == GiantToad.State.SIT:
			break
	return {"toad": toad, "horde": horde, "hero": hero, "hits": hits, "place": place}


func test_its_tongue_pulls_the_hero_in() -> void:
	var one := _tongue(false)
	check_equal(one.hits, 1, "it hurts once")
	check_near(one.hero.distance_to(one.place), GiantToad.PULLS_TO, 0.15, "right in front of it")
	check_equal(one.toad.tip, Vector2.INF, "and its tongue is in again")
	check_equal(one.horde.boss_weak, 1.0, "that's no weak moment")


func test_a_step_aside_and_it_is_stuck_and_weak() -> void:
	var one := _tongue(true)
	var toad: GiantToad = one.toad
	var horde: Horde = one.horde
	check_equal(one.hits, 0, "missed")
	check(toad.is_stuck(), "stuck")
	horde.wound(0, one.hero, 100, &"pickaxe")
	check_equal(horde.health[0], 1000 - roundi(100 * GiantToad.WEAK), "every hit does more")
	for tick: int in 30 * 3:
		check_equal(toad.tick(horde, one.place + Vector2(0.0, 0.8)), 0, "you can stand right by it")
	for tick: int in 15:
		toad.tick(horde, HERO + Vector2(9.0, 9.0))
	check(not toad.is_stuck(), "until it gets loose")
	horde.wound(0, one.hero, 100, &"pickaxe")
	check_equal(horde.health[0], 900 - roundi(100 * GiantToad.WEAK), "then it's as strong as before")


func test_it_lands_where_you_can_walk() -> void:
	var map := GroundMap.from_file("res://data/places/marsh.json") as WorldMap
	map.begin(4)
	var horde := Horde.new(_kinds, map, 7)
	for number: int in 6:
		var hero := map.nearest_walkable(Vector2(map.start) + Vector2.from_angle(number * 2.4) * (6.0 + number * 9.0))
		var toad := _fight(horde, map, hero)
		var landings := 0
		for tick: int in 30 * 14:
			horde.tick(hero, Vector2.ZERO)
			var was_away := toad.is_away()
			toad.tick(horde, hero)
			hero = toad.pull(hero, Horde.TICK)
			check(map.can_walk(hero), "the hero is never pulled into something")
			if was_away and not toad.is_away():
				landings += 1
				check(map.can_walk(Vector2(horde.x[toad.find(horde)], horde.z[toad.find(horde)])), "on the ground")
		check(landings > 1, "it jumped")


func test_whoever_it_lands_on_is_shoved_out() -> void:
	var map := _open_field()
	var horde := Horde.new(_kinds, map, 7)
	var toad := _fight(horde, map, HERO)
	toad._has_landed = true
	toad._go_to(GiantToad.State.DUCK)
	var hero := HERO
	for tick: int in 30 * 3:
		horde.tick(hero, Vector2.ZERO)
		toad.tick(horde, hero)
		hero = toad.pull(hero, Horde.TICK)
	check(hero.distance_to(Vector2(horde.x[0], horde.z[0])) > GiantToad.TOUCHES, "not inside it any more")
