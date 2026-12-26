class_name Settings
extends RefCounted
## What the player likes, kept on the phone. Everything that sounds, shakes or flashes asks here.

const FILE := "user://settings.cfg"
const MOST := 10  # of a volume
const MUSIC_BUS := &"Music"
const SOUND_BUS := &"Sounds"

static var file: String = FILE  # tests use another one
static var music: int = 7
static var sounds: int = 10
static var vibration: bool = true
static var shake: bool = true
static var flashes: bool = true
static var tests: bool = false  # the test buttons; five taps on the version in the menu


static func _static_init() -> void:
	load_all()


static func load_all() -> void:
	var saved := ConfigFile.new()
	if saved.load(file) == OK:
		music = clampi(int(saved.get_value("sound", "music", music)), 0, MOST)
		sounds = clampi(int(saved.get_value("sound", "sounds", sounds)), 0, MOST)
		vibration = bool(saved.get_value("feel", "vibration", vibration))
		shake = bool(saved.get_value("feel", "shake", shake))
		flashes = bool(saved.get_value("feel", "flashes", flashes))
		tests = bool(saved.get_value("hidden", "tests", tests))
	use_volumes()


## As in a new game. Not kept.
static func use_defaults() -> void:
	music = 7
	sounds = MOST
	vibration = true
	shake = true
	flashes = true
	tests = false
	use_volumes()


static func save_all() -> void:
	var saved := ConfigFile.new()
	saved.set_value("sound", "music", music)
	saved.set_value("sound", "sounds", sounds)
	saved.set_value("feel", "vibration", vibration)
	saved.set_value("feel", "shake", shake)
	saved.set_value("feel", "flashes", flashes)
	saved.set_value("hidden", "tests", tests)
	var problem := saved.save(file)
	if problem != OK:
		push_warning("Settings weren't kept: %s" % error_string(problem))


static func use_volumes() -> void:
	_use_volume(MUSIC_BUS, music)
	_use_volume(SOUND_BUS, sounds)


## Times how much something shakes.
static func shake_part() -> float:
	return 1.0 if shake else 0.0


## Times how bright the whole screen flashes.
static func flash_part() -> float:
	return 1.0 if flashes else 0.0


static func _use_volume(bus: StringName, volume: int) -> void:
	var number := AudioServer.get_bus_index(bus)
	if number < 0:
		number = AudioServer.bus_count
		AudioServer.add_bus(number)
		AudioServer.set_bus_name(number, bus)
	var part := float(volume) / MOST
	AudioServer.set_bus_mute(number, volume == 0)
	AudioServer.set_bus_volume_db(number, linear_to_db(maxf(part * part, 0.0001)))  # squared sounds even
