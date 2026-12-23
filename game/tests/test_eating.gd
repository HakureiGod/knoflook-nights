extends TestCase
## Eating: three bites, then it's done.


func test_three_bites() -> void:
	var show := EatShow.new()
	var bites: Array[int] = []
	show.bitten.connect(func(number: int) -> void: bites.append(number))
	check_equal(show.left_to_eat(), 0.0, "nothing going on")
	show.begin(Vector2.ONE)
	check_equal(show.left_to_eat(), 1.0, "all still to eat")
	for frame: int in 120:
		show.show_eating(Vector3.ZERO, 1.0 / 60.0)
	check_equal(bites, [1, 2, 3] as Array[int], "every bite once")
	check_equal(show.left_to_eat(), 0.0, "all eaten")
	check_equal(show.multimesh.visible_instance_count, 0, "nothing stays behind")
	show.free()


func test_a_new_one_starts_again() -> void:
	var show := EatShow.new()
	var bites: Array[int] = []
	show.bitten.connect(func(number: int) -> void: bites.append(number))
	show.begin(Vector2.ONE)
	show.show_eating(Vector3.ZERO, 0.25)
	show.begin(Vector2.ONE)
	show.show_eating(Vector3.ZERO, 2.0)
	check_equal(bites, [1, 1, 2, 3] as Array[int], "the second is eaten whole, also in one slow frame")
	show.free()


func test_sparkles_fade_within_a_second() -> void:
	var before := 0
	for age: float in [0.05, 0.35, 0.65, 0.95]:
		var all := 0  # how big they are together
		for number: int in HealingSparkles.COUNT:
			all += HealingSparkles.size_at(age, number) + 1
		check(before == 0 or all < before, "smaller at %.2f: %d after %d" % [age, all, before])
		before = all
	var sparkles := HealingSparkles.new()
	sparkles.begin()
	sparkles.show_sparkles(Vector3.ZERO, 0.1)
	check_equal(sparkles.multimesh.visible_instance_count, HealingSparkles.COUNT, "all at first")
	sparkles.show_sparkles(Vector3.ZERO, 0.91)
	check_equal(sparkles.multimesh.visible_instance_count, 0, "none after a second")
	sparkles.free()
