extends TestCase
## Nora, her Fireball and the Phoenix.

const HERO := Vector2(20.0, 20.0)
const TRY := "user://test_nora.cfg"


func _slimes(places: Array[Vector2], health: int) -> Horde:
	var horde := Horde.new(EnemyKind.load_all(), GroundMap.from_rows(["."]), 7)
	horde.clear()
	for i: int in places.size():
		horde.add(0, health, HERO, Vector2.ZERO)
		horde.x[i] = HERO.x + places[i].x
		horde.z[i] = HERO.y + places[i].y
	return horde


func test_reaching_dawn_brings_her_for_free() -> void:
	Memory.file = TRY
	Memory.wipe()
	Characters.tried = &""
	Goals.begin_night()
	var nora := Characters.find(&"nora")
	check(not Characters.has(nora) and not Characters.has_come(nora), "not yet")
	Goals.is_trial = true
	Goals.count(&"dawn")
	check(not Characters.has(nora), "a test night doesn't count")
	Goals.begin_night()
	Goals.count(&"dawn")
	check(Characters.has(nora), "then she plays with you")
	Characters.choose(nora)
	Memory.load_all()
	check(Characters.current() == nora, "also after closing the game")
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()
	Goals.begin_night()


func test_she_has_all_her_pictures() -> void:
	var nora := Characters.find(&"nora")
	var pictures := Hero.pictures_of(nora)
	check_equal(pictures.size(), 16, "standing and running, both ways")
	for tenth: int in 20:
		for side: bool in [true, false]:
			for walks: bool in [true, false]:
				check(pictures.has(Hero.picture_of(nora, side, walks, tenth / 10.0)), "each is there")


func test_a_fireball_explodes_and_they_burn() -> void:
	var horde := _slimes([Vector2(4.0, 0.0), Vector2(4.6, 0.6), Vector2(-6.0, 0.0)], 1000)
	horde.speed_part = 0.0
	var kind := WeaponKind.find(WeaponKind.load_all(), &"fireball").at_level(1)
	kind.seconds = 100.0
	var ball := ExplodingWeapon.new()
	ball.use(kind)
	var lost := PackedInt32Array()
	for tick: int in 30 * 5:
		horde.tick(HERO, Vector2.ZERO)
		ball.tick(horde, HERO)
		ball.show_weapon(Vector3.ZERO, 0.5)
		if tick == 20:
			lost = [1000 - horde.health[0], 1000 - horde.health[1], 1000 - horde.health[2]]
	check(lost[0] >= 9 and lost[1] >= 9, "both are hit at once: %s" % str(lost))
	check_equal(horde.health[2], 1000, "not the one on the other side")
	var burnt := 1000 - horde.health[0] - lost[0]
	check(burnt >= 9 and burnt <= 15, "then it burns for two seconds (%d)" % burnt)
	check(not horde.has_burning(), "and goes out")
	ball.free()


func test_the_dead_and_the_new_dont_burn() -> void:
	var horde := _slimes([Vector2(3.0, 0.0), Vector2(3.0, 0.2), Vector2(9.0, 0.0)], 1000)
	var kind := WeaponKind.find(WeaponKind.load_all(), &"fireball").at_level(1)
	horde.ignite(HERO + Vector2(3.0, 0.0), kind)
	check(horde.is_burning(0) and horde.is_burning(1) and not horde.is_burning(2), "the two near it")
	horde.take_away(0)
	check(not horde.is_burning(0) and horde.is_burning(1), "whoever takes the place keeps their own")
	horde.add(0, 1000, HERO, Vector2.ZERO)
	check(not horde.is_burning(2), "somebody new is fine")
	horde.park()
	horde.unpark()
	check(horde.is_burning(1), "also after the dungeon")


func test_her_fire_burns_longer() -> void:
	var build := Build.new(1, &"fireball")
	var normal := build.weapon(&"fireball").burn_seconds
	build.lasting = Characters.find(&"nora").boosts
	check_near(build.weapon(&"fireball").burn_seconds, normal * 1.5, 0.01, "half as long again")


func test_the_phoenix_dives_at_the_group() -> void:
	var places: Array[Vector2] = [Vector2(-5.0, 0.0)]
	for i: int in 8:
		places.append(Vector2(5.0, 0.0) + Vector2.from_angle(i) * 0.7)
	var horde := _slimes(places, 100000)
	var kind := Build.new().evolution_of(&"fireball")
	kind.seconds = 100.0  # one dive
	var bird := DivingWeapon.new()
	bird.use(kind)
	var furthest := 0.0
	var fire := 0
	for tick: int in 30 * 7:
		horde._ticks += 1
		bird.tick(horde, HERO)
		bird.show_weapon(Vector3.ZERO, 0.5)
		furthest = maxf(furthest, bird.ground().distance_to(HERO))
		fire = maxi(fire, bird._flames.multimesh.visible_instance_count)
	check_equal(horde.health[0], 100000, "not at the one alone")
	check(range(1, 9).filter(func(i: int) -> bool: return horde.health[i] < 100000).size() >= 6, "but through the group")
	check(furthest > 5.5, "all the way")
	check(fire > 5 and bird._trails.is_empty(), "a trail of fire that goes out")
	check(bird.ground().distance_to(HERO) < 2.6, "and back round her")
	bird.free()
