extends TestCase
## The Treant: when it comes, how it follows, and its roots.

const HERO := Vector2(20.0, 20.0)

var _kinds := EnemyKind.load_all()


func _horde() -> Horde:
	var horde := Horde.new(_kinds, GroundMap.from_rows(["."]), 7)
	horde.clear()
	return horde


func _fight(horde: Horde, away: Vector2) -> Boss:
	var boss := Boss.new(EnemyKind.find(_kinds, &"treant"))
	boss.most_health = 1000
	horde.add_at(boss.kind, 1000, HERO + away, Vector2.ZERO)
	return boss


func test_it_comes_once_at_its_own_time_and_others_stay_away() -> void:
	var horde := _horde()
	var waves := Waves.from_file("res://data/waves/greenwood.json", _kinds)
	check(waves.errors.is_empty(), "the file is right")
	var calls: Array[int] = [0]
	waves.boss_due.connect(func(_kind: int) -> void: calls[0] += 1)
	waves.seconds = 479.0
	waves.tick(horde, HERO, Vector2.ZERO)
	check_equal(calls[0], 0, "not too early")
	for tick: int in 60:
		waves.tick(horde, HERO, Vector2.ZERO)
	check_equal(calls[0], 1, "only once")
	var before := _come_in(waves, 300)
	waves.send_boss(waves.bosses[0].kind, horde, HERO)
	check(horde.has_kind(waves.bosses[0].kind), "it is here")
	horde.count = 1
	horde.kind[0] = waves.bosses[0].kind
	for tick: int in 300:
		waves.tick(horde, HERO, Vector2.ZERO)
	check(horde.count - 1 < before * 0.6, "fewer others come (%d, was %d)" % [horde.count - 1, before])


func _come_in(waves: Waves, ticks: int) -> int:
	var horde := _horde()
	for tick: int in ticks:
		waves.tick(horde, HERO, Vector2.ZERO)
	return horde.count


func test_it_never_loses_the_hero() -> void:
	var horde := _horde()
	var boss := _fight(horde, Vector2(0.0, -10.0))
	var hero := HERO
	for tick: int in 30 * 20:
		hero.x += 0.13
		horde.tick(hero, Vector2.RIGHT)
	var me := boss.find(horde)
	check(Vector2(horde.x[me], horde.z[me]).distance_to(hero) <= Horde.BOSS_FURTHEST + 0.2, "it stays near")


func test_roots_warn_first_and_can_be_dodged() -> void:
	var horde := _horde()
	var boss := _fight(horde, Vector2(0.0, -6.0))
	var warned := false
	var hurt_at := -1
	var warned_at := -1
	for tick: int in 30 * 5:
		var damage := boss.tick(horde, HERO)
		if not warned and not boss.roots.is_empty():
			warned = true
			warned_at = tick
		if damage > 0 and hurt_at < 0:
			hurt_at = tick
	check(warned and hurt_at - warned_at >= 24, "a red spot comes well before the roots (%d ticks)" % (hurt_at - warned_at))
	# Someone who walks to the side all the time is never hit.
	horde = _horde()
	boss = _fight(horde, Vector2(0.0, -6.0))
	var hero := HERO
	var hits := 0
	for tick: int in 30 * 12:
		hero.x += 4.0 / 30.0
		horde.tick(hero, Vector2.RIGHT)
		hits += int(boss.tick(horde, hero) > 0)
	check_equal(hits, 0, "walking on is enough")


func test_it_stands_still_while_it_attacks_and_roots_end_with_it() -> void:
	var horde := _horde()
	var boss := _fight(horde, Vector2(0.0, -6.0))
	while boss.roots.is_empty():
		horde.tick(HERO, Vector2.ZERO)
		boss.tick(horde, HERO)
	var from := horde.z[0]
	horde.tick(HERO, Vector2.ZERO)
	check_equal(horde.z[0], from, "it stands still")
	horde.clear()
	check_equal(boss.tick(horde, HERO), 0, "no more damage")
	check(boss.roots.is_empty(), "no more roots")


func test_what_it_leaves_can_be_reached() -> void:
	var rows: PackedStringArray = ["......", ".~~~~.", ".~~~~.", ".~~~~.", "......"]
	var map := GroundMap.from_rows(rows)
	for point: Vector2 in [Vector2(-8.0, -8.0), Vector2(15.0, 3.0), Vector2(3.0, 2.5)]:
		check(map.can_walk(map.nearest_walkable(point)), "%s ends up on the ground" % point)


func test_red_spots_fade_and_turn_white_just_before_the_roots() -> void:
	var comes := Boss.Root.WARNING
	check_equal(RootView.spot_strength(-0.1), 0.0, "nothing before its time")
	check(RootView.spot_strength(0.1) > 0.0 and RootView.spot_strength(0.1) < 1.0, "it fades in")
	check_equal(RootView.spot_strength(0.5), 1.0, "then it's clear")
	check_equal(RootView.spot_white(0.5), 0.0, "and red")
	check_equal(RootView.spot_white(comes - 0.14), 0.0, "red until the last moment")
	check_equal(RootView.spot_white(comes - 0.07), 1.0, "then quickly white")
	check(RootView.spot_strength(comes + 0.15) > 0.0 and RootView.spot_strength(comes + 0.15) < 1.0, "it fades out")
	check_equal(RootView.spot_strength(comes + 0.31), 0.0, "and is gone")


func test_heavy_steps_drop_at_once_and_rise_slowly() -> void:
	var heights: Array[int] = []
	for number: int in 12:
		heights.append(HordeView.stomp_height((number + 0.5) / 12.0, 3))
	check_equal(heights, [0, 1, 2, 3, 3, 3, 0, 1, 2, 3, 3, 3] as Array[int], "twice in a round")


func test_a_fallen_boss_shakes_crumbles_and_is_gone() -> void:
	var kinds := EnemyKind.load_all()
	var treant := EnemyKind.find(kinds, &"treant")
	var looks: Array[Texture2D] = []
	for kind: EnemyKind in kinds:
		looks.append(load(HordeView.ART + kind.last_picture() + ".png"))
	var bursts := Bursts.new(looks)
	var fall := BossFall.new(bursts, looks)
	fall.begin(Vector2.ONE, treant)
	fall._process(0.2)
	check_equal(fall.multimesh.visible_instance_count, 1, "still there")
	check(bursts._bits.is_empty(), "no pieces yet")
	fall._process(0.4)
	check(not bursts._bits.is_empty(), "it crumbles")
	fall._process(0.6)
	check_equal(fall.multimesh.visible_instance_count, 0, "gone")
	fall.free()
	bursts.free()
