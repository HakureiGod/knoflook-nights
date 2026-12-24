extends TestCase
## Hits you can feel: the shake, the red edge, the short freeze, and fewer numbers in a crowd.


func test_shake_dies_away_in_whole_pixels() -> void:
	var shake := Shake.new()
	check_equal(shake.tick(0.1), Vector2.ZERO, "still")
	shake.start(4.0, 0.4)
	var most := 0.0
	for frame: int in 10:
		var now := shake.tick(1.0 / 60.0)
		most = maxf(most, now.length())
		check_equal(now, now.round(), "whole pixels")
	check(most >= 2.0 and most <= 6.0, "it shakes %.1f pixels" % most)
	shake.start(1.0, 5.0)
	shake.tick(0.4)
	check_equal(shake.tick(0.0), Vector2.ZERO, "a weak one doesn't take over a strong one")


func test_numbers_in_a_crowd() -> void:
	check(DamageNumbers.is_worth_it(1, 20.0, 0), "all of them when it's calm")
	check(not DamageNumbers.is_worth_it(20, 20.0, DamageNumbers.CALM), "not the usual ones when it's busy")
	check(DamageNumbers.is_worth_it(30, 20.0, DamageNumbers.CALM), "but the bigger ones")
	check(not DamageNumbers.is_worth_it(30, 20.0, DamageNumbers.CROWDED), "not when it's very busy")
	check(DamageNumbers.is_worth_it(60, 20.0, DamageNumbers.CROWDED), "the really big ones always")


func test_a_harder_hit_is_redder() -> void:
	check(HurtEdge.flash_for(0.3) > HurtEdge.flash_for(0.1), "redder")
	check_near(HurtEdge.flash_for(0.9), 1.0, 0.001, "but never more than all")


func test_the_field_stands_still_for_a_moment() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/world/test_field.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	field._horde.add(0, 1000, field._hero.place, Vector2.ZERO)
	var last := field._horde.count - 1
	field._horde.x[last] = field._hero.place.x + 0.9
	field._horde.z[last] = field._hero.place.y
	field._touch_hero()
	check(field._health.left < Health.START and field._health.left > 0, "hit")
	var seconds := field._waves.seconds
	field._process(0.03)
	check_equal(field._waves.seconds, seconds, "it stands still")
	check(field._hurt_edge.visible, "with a red edge")
	for frame: int in 10:
		field._process(0.03)
	check(field._waves.seconds > seconds, "and goes on")
	field.free()
