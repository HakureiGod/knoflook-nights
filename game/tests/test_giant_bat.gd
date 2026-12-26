extends TestCase
## The boss of the Old Mine: its screams, its swoops, and the stones.

const HERO := Vector2(20.0, 20.0)

var _kinds := EnemyKind.load_all()


func _open_field() -> GroundMap:
	var rows: Array = []
	rows.resize(40)
	rows.fill(".".repeat(40))
	return GroundMap.from_rows(rows)


func _fight(horde: Horde, map: GroundMap, hero: Vector2, health: int = 1000) -> GiantBat:
	horde.clear()
	var bat := GiantBat.new(EnemyKind.find(_kinds, &"giant_bat"), map, 3)
	bat.most_health = 1000
	horde.add_at(bat.kind, health, hero + Vector2(0.0, -4.0), Vector2.ZERO)
	return bat


func test_it_comes_in_the_mine_and_the_nightmare_comes_last() -> void:
	var waves := Waves.from_file("res://data/waves/mine.json", _kinds)
	check(waves.errors.is_empty(), "the file is right")
	check_equal(waves.bosses.map(func(boss: Waves.BossTime) -> StringName: return _kinds[boss.kind].id),
		[&"giant_bat", &"giant_bat", &"nightmare"], "who comes")
	var kind := _kinds[waves.bosses[0].kind]
	check(BossShow.LOOKS.has(kind.id), "it has its entrance")
	for picture: StringName in [kind.ready_picture, kind.dazed_picture]:
		check(ResourceLoader.exists(HordeView.ART + picture + ".png"), "%s exists" % picture)


func test_all_enemies_fit_on_the_sheet() -> void:
	var view := HordeView.new(Horde.new(_kinds, _open_field(), 1), _kinds, 10)
	check(view._sheet.texture.get_height() <= SpriteSheet.MOST_HEIGHT, "%d high" % view._sheet.texture.get_height())
	view.free()


func test_it_does_everything_and_warns_before_it_hurts() -> void:
	var map := _open_field()
	var horde := Horde.new(_kinds, map, 7)
	var bat := _fight(horde, map, HERO)
	var states: Dictionary = {}
	var first_hit := -1
	for tick: int in 30 * 30:
		horde.tick(HERO, Vector2.ZERO)
		var damage := bat.tick(horde, HERO)
		states[bat._state] = true
		if damage > 0 and first_hit < 0:
			first_hit = tick
	check_equal(states.size(), GiantBat.State.size(), "every attack comes by")
	check(first_hit > (GiantBat.REST + 0.8) * 30, "the first hit comes after a warning (tick %d)" % first_hit)


func test_a_step_out_of_the_lane_is_enough() -> void:
	var map := _open_field()
	var horde := Horde.new(_kinds, map, 7)
	var bat := _fight(horde, map, HERO)
	var hero := HERO
	var hits := 0
	for tick: int in 30 * 5:
		if bat._state == GiantBat.State.AIM and bat._since >= GiantBat.AIM_SECONDS - GiantBat.LANE_STAYS:
			hero += (bat.lane_to - bat.lane_from).normalized().orthogonal() * 4.0 * Horde.TICK
		horde.tick(hero, Vector2.ZERO)
		hits += int(bat.tick(horde, hero) > 0)
		if bat.is_dazed():
			break
	check(bat.is_dazed(), "it landed")
	check_equal(hits, 0, "and missed")
	check_near(bat.height, 0.3, 0.31, "on the ground")
	var me := bat.find(horde)
	check(Vector2(horde.x[me], horde.z[me]).distance_to(hero) < 5.0, "within reach of the hero")


func test_you_can_slip_through_every_ring() -> void:
	var map := _open_field()
	for health: int in [1000, 300]:
		var horde := Horde.new(_kinds, map, 7)
		var bat := _fight(horde, map, HERO, health)
		var me := bat.find(horde)
		bat._begin(GiantBat.State.SCREAM, Vector2(horde.x[me], horde.z[me]), HERO, health < 500)
		var hero := HERO
		var hits := 0
		var screams: Array[int] = [0]
		bat.screamed.connect(func() -> void: screams[0] += 1)
		for tick: int in 30 * 8:
			if bat._state == GiantBat.State.AIM:
				break
			# Walks to the gap of the ring that is nearest.
			for ring: GiantBat.Ring in bat.rings:
				var away := hero - ring.middle
				if ring.metres < away.length() + 0.5:
					var goal := ring.middle + Vector2.from_angle(ring.gap) * away.length()
					hero = hero.move_toward(goal, 4.0 * Horde.TICK)
					break
			horde.tick(hero, Vector2.ZERO)
			hits += int(bat.tick(horde, hero) > 0)
			if bat._state == GiantBat.State.FLOAT and bat.rings.is_empty():
				break
		check_equal(screams[0], GiantBat.RINGS_ANGRY if health < 500 else GiantBat.RINGS, "so many rings")
		check_equal(hits, 0, "somebody who looks for the gaps isn't hit")


func test_rock_stops_the_sound() -> void:
	var map := GroundMap.from_file("res://data/places/mine.json") as EndlessMap
	map.begin(2)
	var ring := GiantBat.Ring.new(Vector2(0.5, 0.5), 0.0)
	var bat := GiantBat.new(EnemyKind.find(_kinds, &"giant_bat"), map)
	bat.rings.append(ring)
	for tick: int in 30 * 5:
		bat._spread_rings()
		if ring.metres > 10.7:
			break
	var gone := ring.is_gone.count(true)
	check(gone > 12 and gone < GiantBat.PARTS, "some parts ended at a wall (%d of %d)" % [gone, GiantBat.PARTS])


func test_it_lands_where_you_can_walk() -> void:
	var map := GroundMap.from_file("res://data/places/mine.json") as EndlessMap
	map.begin(4)
	var bat := GiantBat.new(EnemyKind.find(_kinds, &"giant_bat"), map)
	for number: int in 40:
		var hero := map.nearest_walkable(Vector2.from_angle(number) * number * 0.8)
		bat._aim_lane(hero + Vector2.from_angle(number * 1.7) * 4.0, hero)
		check(map.can_walk(bat.lane_to), "on the floor")


func test_the_warning_never_reaches_behind_the_camera() -> void:
	var camera := FieldCamera.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(camera)
	camera.follow(Vector3.ZERO)
	var whole := GiantBatView.in_front(camera, Vector2(-5.0, 0.0), Vector2(5.0, -6.0))
	check_equal(whole, PackedVector2Array([Vector2(-5.0, 0.0), Vector2(5.0, -6.0)]), "all of it is in sight")
	var cut := GiantBatView.in_front(camera, Vector2(0.0, 80.0), Vector2(0.0, -10.0))
	check(cut[0].y < 60.0 and cut[0].y > 10.0 and cut[1].y == -10.0, "cut off at the camera: %.1f" % cut[0].y)
	check(not camera.is_position_behind(Vector3(cut[0].x, 0.0, cut[0].y)), "so it has a place on the screen")
	check(GiantBatView.in_front(camera, Vector2(0.0, 80.0), Vector2(4.0, 90.0)).is_empty(), "or nothing at all")
	camera.free()
