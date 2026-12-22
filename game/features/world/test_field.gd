class_name TestField
extends Control
## The test field: a patch of Greenwood to walk round in, with a horde of slimes to fight and to see
## how many the phone can handle.

const PLACE := "res://data/places/greenwood.json"
const WAVES := "res://data/waves/greenwood.json"
const BOOT_SCENE := "res://features/menus/boot.tscn"
const NIGHTFALL_SECONDS := 4.0
const LUCK_SEED := 4242
const MOST_TICKS := 3  # in one frame; after a hiccup the horde skips the rest instead of racing
const STATS_SECONDS := 0.5
const RING_PUSH := 2.5  # metres

@onready var _screen: RetroScreen = %RetroScreen
@onready var _steering: Steering = %Steering
@onready var _version: Label = %Version
@onready var _light_button: Button = %LightButton
@onready var _back_button: Button = %BackButton
@onready var _stats_label: Label = %Stats
@onready var _size_buttons: HBoxContainer = %SizeButtons
@onready var _clock: Label = %Clock
@onready var _new_night_button: Button = %NewNightButton
@onready var _minute_button: Button = %MinuteButton
@onready var _level_button: Button = %LevelButton
@onready var _level_bar: ProgressBar = %LevelBar
@onready var _level: Label = %Level
@onready var _cards: LevelCards = %LevelCards
@onready var _measure_button: Button = %MeasureButton
@onready var _report_panel: Control = %ReportPanel
@onready var _report: Label = %Report
@onready var _copy_button: Button = %CopyButton
@onready var _close_button: Button = %CloseButton

var _map: GroundMap
var _camera := FieldCamera.new()
var _hero: Hero
var _darkness: float = 1.0
var _wanted_darkness: float = 1.0
var _horde: Horde
var _horde_view: HordeView
var _waves: Waves  # null while there is a test crowd
var _build: Build
var _levels_to_choose: int = 0
var _cloves := Cloves.new()
var _clove_view := CloveView.new(_cloves)
var _cloud := GarlicCloud.new(WeaponKind.load_all()[0])
var _ring := LightRing.new()
var _killed: int = 0
var _tick_time: float = 0.0
var _last_frame_usec: int = 0
var _stats := FrameStats.new()
var _measure := HordeMeasure.new()


func _ready() -> void:
	_map = GroundMap.from_file(PLACE)
	for problem: String in _map.errors:
		push_error("%s: %s" % [PLACE, problem])
	_build_world()
	_version.text = BootScreen.version_text()
	_light_button.pressed.connect(_switch_light)
	_back_button.pressed.connect(func() -> void: get_tree().change_scene_to_file(BOOT_SCENE))
	_screen.resized_world.connect(_fit)
	_fit(_screen.world_size())
	NightLight.apply(_darkness)
	_follow_hero()
	_set_up_horde_buttons()
	_cards.chosen.connect(_choose_card)
	_begin_night()


func _process(delta: float) -> void:
	_count_frame()
	if _darkness != _wanted_darkness:
		_darkness = move_toward(_darkness, _wanted_darkness, delta / NIGHTFALL_SECONDS)
		NightLight.apply(_darkness)
	_hero.walk(_steering.direction(), delta)
	_follow_hero()
	_move_horde(delta)


func _build_world() -> void:
	var world := Node3D.new()
	world.add_child(Ground.new(_map))
	var scenery := Scenery.new(_map, LUCK_SEED)
	var things := SpriteBatch.new(SpriteSheet.new(Scenery.pictures()), scenery.items.size())
	for item: Dictionary in scenery.items:
		things.add(item.picture, item.foot)
	world.add_child(things)
	_hero = Hero.new(_map)
	world.add_child(_hero)
	var kinds := EnemyKind.load_all()
	_horde = Horde.new(kinds, _map, LUCK_SEED)
	_horde_view = HordeView.new(_horde, kinds, HordeMeasure.SIZES.max())
	world.add_child(_horde_view)
	world.add_child(_clove_view)
	world.add_child(_cloud)
	world.add_child(_ring)
	world.add_child(_camera)
	var bursts := Bursts.new(kinds)
	var numbers := DamageNumbers.new(_camera)
	world.add_child(bursts)
	world.add_child(numbers)
	_horde.hurt.connect(numbers.add)
	_horde.died.connect(func(place: Vector2, kind: int) -> void:
		_killed += 1
		bursts.add_dead(place, kind)
		_cloves.drop(place, kinds[kind].cloves, _hero.place))
	_screen.add_world(world)


func _fit(pixels: Vector2i) -> void:
	_camera.fit(pixels)
	_horde.set_view(_camera.half_width(), _camera.widening(), _camera.sight_below())


func _move_horde(delta: float) -> void:
	var started := Time.get_ticks_usec()
	_tick_time = minf(_tick_time + delta, Horde.TICK * MOST_TICKS)
	while _tick_time >= Horde.TICK:
		_tick_time -= Horde.TICK
		if _waves != null:
			_waves.tick(_horde, _hero.place, _hero.heading)
		_horde.tick(_hero.place, _hero.heading)
		_cloud.tick(_horde, _hero.place)
		_gather(_cloves.tick(_hero.place, _build.boost(&"pickup")))
	var moved := Time.get_ticks_usec()
	_clock.text = _waves.clock_text() if _waves != null else ""
	_horde_view.show_horde(_tick_time / Horde.TICK)
	_clove_view.show_cloves(_tick_time / Horde.TICK)
	var shown := Time.get_ticks_usec()
	_add_part(&"move", (moved - started) / 1000.0)
	_add_part(&"place", (shown - moved) / 1000.0)


func _gather(worth: int) -> void:
	if worth == 0 or _waves == null:  # no cards in a test crowd: they would stop the measuring
		return
	_levels_to_choose += _build.gather(worth)
	_show_level()
	if _levels_to_choose > 0 and not _cards.visible:
		_ring.start(_hero.foot())
		_horde.push_back(_hero.place, LightRing.REACH, RING_PUSH)
		_offer_cards()


func _offer_cards() -> void:
	_steering.release()  # the finger may be lifted while the game stands still
	get_tree().paused = true
	_cards.show_cards(_build.level - _levels_to_choose + 1, _build.offer())


func _choose_card(id: StringName) -> void:
	_levels_to_choose -= 1
	_build.choose(id)
	_use_build()
	if _levels_to_choose > 0:
		_offer_cards()
	else:
		get_tree().paused = false
		_last_frame_usec = 0  # the time spent choosing isn't a slow frame


func _use_build() -> void:
	_cloud.use(_build.weapon(Build.START_WEAPON))
	_hero.speed = Hero.SPEED * _build.boost(&"walking")
	_show_level()


func _show_level() -> void:
	_level_bar.value = _build.gathered / _build.needed()
	_level.text = "Level %d" % _build.level


## Measured from frame to frame by the clock: Godot's own delta is smoothed and would hide hiccups.
func _count_frame() -> void:
	var now := Time.get_ticks_usec()
	var frame_seconds := (now - _last_frame_usec) / 1000000.0
	var is_first := _last_frame_usec == 0
	_last_frame_usec = now
	if is_first:
		return
	_add_part(&"draw", RenderingServer.get_frame_setup_time_cpu() + _screen.draw_ms())
	_stats.add_frame(frame_seconds)
	if _measure.is_running():
		_measure.stats.add_frame(frame_seconds)
		_measure.frame(frame_seconds)
	if _stats.seconds >= STATS_SECONDS:
		_stats_label.text = "%.0f fps · %d slimes\nslowest %.0f ms · %d killed\n%s" % [
			_stats.fps(), _horde.count, _stats.slowest_ms, _killed, _stats.parts_text()]
		if _measure.is_running():
			_stats_label.text += "\n" + _measure.progress()
		_stats.clear()


func _add_part(part: StringName, milliseconds: float) -> void:
	_stats.add_part(part, milliseconds)
	if _measure.is_running():
		_measure.stats.add_part(part, milliseconds)


func _set_up_horde_buttons() -> void:
	for wanted: int in HordeMeasure.SIZES:
		var button := Button.new()
		button.text = str(wanted)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(func() -> void:
			_measure.stop()
			_set_horde_size(wanted))
		_size_buttons.add_child(button)
	_new_night_button.pressed.connect(_begin_night)
	_minute_button.pressed.connect(func() -> void:
		if _waves != null:
			_waves.seconds += 60.0)
	_level_button.pressed.connect(func() -> void:
		_gather(ceili((_build.needed() - _build.gathered) / _build.boost(&"cloves"))))
	add_child(_measure)
	_measure.size_wanted.connect(_set_horde_size)
	_measure.finished.connect(func(report: String) -> void:
		_report.text = report
		_copy_button.text = "Copy"
		_report_panel.show())
	_measure_button.pressed.connect(_measure.start)
	_copy_button.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(_report.text)
		_copy_button.text = "Copied")
	_close_button.pressed.connect(_report_panel.hide)


func _begin_night() -> void:
	_measure.stop()
	_start_over()
	_waves = Waves.from_file(WAVES, EnemyKind.load_all(), randi())


func _start_over() -> void:
	_killed = 0
	_horde.clear()
	_cloves.clear()
	_build = Build.new(randi())
	_use_build()


## Starts the horde again from out of sight, so every size begins the same way.
func _set_horde_size(wanted: int) -> void:
	_waves = null
	_start_over()
	_horde.set_count(wanted, _hero.place)


func _follow_hero() -> void:
	RenderingServer.global_shader_parameter_set("hero_position", _hero.foot())
	_camera.follow(_hero.foot())
	_cloud.follow(_hero.foot())


func _switch_light() -> void:
	_wanted_darkness = 1.0 - _wanted_darkness
	_light_button.text = "Day" if _wanted_darkness > 0.5 else "Night"
