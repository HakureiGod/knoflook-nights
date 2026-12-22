extends TestCase
## The two camera styles.


func test_flat_camera_moves_in_whole_pixels() -> void:
	var camera := FieldCamera.new()
	camera.use_style(FieldCamera.Style.FLAT)
	camera.follow(Vector3(3.0, 0.0, 3.0))
	var from := camera.position
	camera.follow(Vector3(3.27, 0.0, 3.41))
	var moved := camera.transform.basis.inverse() * (camera.position - from) * FieldCamera.PIXELS_PER_METRE
	check_near(moved.x, roundf(moved.x), 0.001, "across")
	check_near(moved.y, roundf(moved.y), 0.001, "up and down")
	camera.free()


func test_both_show_the_same_size_at_the_hero() -> void:
	var camera := FieldCamera.new()
	camera.fit(Vector2i(216, 480))
	check_near(2.0 * tan(deg_to_rad(camera.fov) / 2.0) * FieldCamera.DISTANCE, 30.0, 0.01, "deep: 480 pixels are 30 metres")
	camera.use_style(FieldCamera.Style.FLAT)
	check_near(camera.size, 30.0, 0.01, "flat: the same")
	camera.free()
