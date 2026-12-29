extends SceneTree
## Runs every game/tests/test_*.gd and reports failures.
##
## From the game folder:
##     godot --headless --path . -s res://tests/run_tests.gd
## In parts, side by side: add "-- 1/3", "-- 2/3" and "-- 3/3".
## Exits with code 1 if any test fails, so GitHub stops the build.


func _initialize() -> void:
	await process_frame  # let the project finish loading
	Account.is_on = false  # nobody is asked for a name, and nothing goes to the server
	Account.file = "user://test_online.cfg"
	Account.load_all()
	Daily.is_on = false  # today's goals would make every day another test
	Settings.use_defaults()  # what somebody chose in the game doesn't matter here
	var total := 0
	var failed := 0
	var files := Array(DirAccess.get_files_at("res://tests"))
	files.sort()
	var part := OS.get_cmdline_user_args()
	if not part.is_empty():
		var numbers := part[0].split("/")
		files = files.filter(func(file: String) -> bool:
			return files.find(file) / 2 % int(numbers[1]) == int(numbers[0]) - 1)  # every script has a .uid beside it
	for file: String in files:
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var test: TestCase = load("res://tests/" + file).new()
		for method: Dictionary in test.get_method_list():
			var method_name: String = method.name
			if not method_name.begins_with("test_"):
				continue
			test.current_test = "%s %s" % [file, method_name]
			var failures_before := test.failures.size()
			await test.call(method_name)
			total += 1
			if test.failures.size() > failures_before:
				failed += 1
		for failure: String in test.failures:
			printerr("FAIL ", failure)
	print("%d tests, %d failed" % [total, failed])
	quit(1 if failed > 0 else 0)
