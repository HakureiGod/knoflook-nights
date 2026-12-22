extends TestCase
## Steering and the hero's walking.

const TOUCH := Vector2(360.0, 1200.0)


func _held() -> Steering:
	var steering := Steering.new()
	steering.press(0, TOUCH)
	return steering


func test_steering_direction_and_strength() -> void:
	var steering := _held()
	check_equal(steering.direction(), Vector2.ZERO, "only touching does nothing")
	steering.drag(TOUCH + Vector2(5.0, 0.0))
	check_equal(steering.direction(), Vector2.ZERO, "a trembling thumb does nothing")
	steering.drag(TOUCH + Vector2(0.0, -Steering.REACH * 0.6))
	check(steering.direction().is_equal_approx(Vector2.UP), "a small push up is full speed")
	steering.release()
	check_equal(steering.direction(), Vector2.ZERO, "letting go stops")
	steering.free()


func test_steering_comes_along() -> void:
	var steering := _held()
	steering.drag(TOUCH + Vector2(500.0, 0.0))
	steering.drag(TOUCH + Vector2(500.0 - Steering.REACH * 1.6, 0.0))
	check(steering.direction().is_equal_approx(Vector2.LEFT), "turning round doesn't take the whole way back")
	steering.free()


func test_second_finger_is_ignored() -> void:
	var steering := _held()
	steering.drag(TOUCH + Vector2(80.0, 0.0))
	var other := InputEventScreenTouch.new()
	other.index = 1
	other.pressed = true
	other.position = Vector2(100.0, 100.0)
	steering._unhandled_input(other)
	other.pressed = false
	steering._unhandled_input(other)
	check(steering.direction().is_equal_approx(Vector2.RIGHT), "still walking right")
	steering.free()


func test_steering_lets_go_when_you_leave_the_game() -> void:
	var steering := _held()
	steering.drag(TOUCH + Vector2(80.0, 0.0))
	steering.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not steering.is_held(), "a call stops the hero")
	steering.free()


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
