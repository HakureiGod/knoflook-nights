extends TestCase
## The thumb stick and the hero's walking.

const TOUCH := Vector2(360.0, 1200.0)
const HERO_AT := Vector2(360.0, 800.0)


func _held_stick(at: Vector2 = TOUCH) -> TouchStick:
	var stick := TouchStick.new()
	stick.hero_at = HERO_AT
	stick.press(0, at)
	return stick


func test_stick_direction_and_strength() -> void:
	var stick := _held_stick()
	check_equal(stick.direction(), Vector2.ZERO, "only touching does nothing")
	stick.drag(TOUCH + Vector2(5.0, 0.0))
	check_equal(stick.direction(), Vector2.ZERO, "a trembling thumb does nothing")
	stick.drag(TOUCH + Vector2(0.0, -TouchStick.REACH * 0.6))
	check(stick.direction().is_equal_approx(Vector2.UP), "a small push up is full speed")
	stick.release()
	check_equal(stick.direction(), Vector2.ZERO, "letting go stops")
	stick.free()


func test_stick_comes_along() -> void:
	var stick := _held_stick()
	stick.drag(TOUCH + Vector2(500.0, 0.0))
	stick.drag(TOUCH + Vector2(500.0 - TouchStick.REACH * 1.6, 0.0))
	check(stick.direction().is_equal_approx(Vector2.LEFT), "turning round doesn't take the whole way back")
	stick.free()


func test_second_finger_is_ignored() -> void:
	var stick := _held_stick()
	stick.drag(TOUCH + Vector2(80.0, 0.0))
	var other := InputEventScreenTouch.new()
	other.index = 1
	other.pressed = true
	other.position = Vector2(100.0, 100.0)
	stick._unhandled_input(other)
	other.pressed = false
	stick._unhandled_input(other)
	check(stick.direction().is_equal_approx(Vector2.RIGHT), "still walking right")
	stick.free()


func test_stick_lets_go_when_you_leave_the_game() -> void:
	var stick := _held_stick()
	stick.drag(TOUCH + Vector2(80.0, 0.0))
	stick.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not stick.is_held(), "a call stops the hero")
	stick.free()


func test_stick_never_covers_the_hero() -> void:
	for away: Vector2 in [Vector2.ZERO, Vector2(20.0, 0.0), Vector2(-60.0, 70.0), Vector2(0.0, -140.0), Vector2(0.0, 300.0)]:
		var stick := _held_stick(HERO_AT + away)
		var free_room := stick.shown_middle().distance_to(HERO_AT) - TouchStick.REACH
		check(free_room >= TouchStick.HERO_ROOM - 0.01, "room left when touching at %s" % away)
		stick.free()


func test_hero_walks_and_stops() -> void:
	var rows: PackedStringArray = []
	for row: int in 20:
		rows.append(".".repeat(20))
	var hero := Hero.new(GroundMap.from_rows(rows))
	hero.place = Vector2(10.0, 10.0)
	for frame: int in 60:
		hero.walk(Vector2.RIGHT, 1.0 / 60.0)
	check_near(hero.place.x, 10.0 + Hero.SPEED, 0.3, "about 4 metres in a second")
	for frame: int in 12:
		hero.walk(Vector2.ZERO, 1.0 / 60.0)
	check_equal(hero.heading, Vector2.ZERO, "stands still within a fifth of a second")
	hero.free()
