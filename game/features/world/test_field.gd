class_name TestField
extends Control
## Milestone 0's test field: a patch of Greenwood to walk round in, with a horde of slimes
## to see how many the phone can handle.

const PLACE := "res://data/places/greenwood.json"
const BOOT_SCENE := "res://features/menus/boot.tscn"
const HERO_ART := "res://assets/art/heroes/"
const HERO_FORWARD := 2.0  # metres: slimes this close in front don't cover the hero
const HERO_SPEED := 4.0  # metres per second
const STICK_REACH := 60.0  # how far to drag for full speed
const HOPS_PER_SECOND := 3.0
const HOP_HEIGHT := 0.16
const NIGHTFALL_SECONDS := 4.0
const LUCK_SEED := 4242
const FIRST_SIZE := 100
const MOST_TICKS := 3  # in one frame; after a hiccup the horde skips the rest instead of racing
const STATS_SECONDS := 0.5

@onready var _screen: RetroScreen = %RetroScreen
@onready var _version: Label = %Version
@onready var _light_button: Button = %LightButton
@onready var _camera_button: Button = %CameraButton
@onready var _back_button: Button = %BackButton
@onready var _stats_label: Label = %Stats
@onready var _size_buttons: HBoxContainer = %SizeButtons
@onready var _measure_button: Button = %MeasureButton
@onready var _report_panel: Control = %ReportPanel
@onready var _report: Label = %Report
@onready var _copy_button: Button = %CopyButton
@onready var _close_button: Button = %CloseButton

var _map: GroundMap
var _camera := FieldCamera.new()
var _heroes: SpriteBatch
var _hero: Vector2
var _hero_picture := &"garlic_blue_left"
var _walked: float = 0.0
var _drag := Vector2.ZERO
var _drag_from := Vector2.ZERO
var _finger: int = -1
var _darkness: float = 1.0
var _wanted_darkness: float = 1.0
var _horde: Horde
var _horde_view: HordeView
var _tick_time: float = 0.0
var _last_frame_usec: int = 0
var _stats := FrameStats.new()
var _measure := HordeMeasure.new()


func _ready() -> void:
	_map = GroundMap.from_file(PLACE)
	for problem: String in _map.errors:
		push_error("%s: %s" % [PLACE, problem])
	_build_world()
	_hero = Vector2(_map.start) + Vector2(0.5, 0.5)
	_version.text = BootScreen.version_text()
	_light_button.pressed.connect(_switch_light)
	_camera_button.pressed.connect(_switch_camera)
	_measure.camera_name = _camera_name()
	_back_button.pressed.connect(func() -> void: get_tree().change_scene_to_file(BOOT_SCENE))
	_screen.resized_world.connect(_fit)
	_fit(_screen.world_size())
	NightLight.apply(_darkness)
	_place_hero()
	_set_up_horde_buttons()
	_set_horde_size(FIRST_SIZE)


func _process(delta: float) -> void:
	_count_frame()
	if _darkness != _wanted_darkness:
		_darkness = move_toward(_darkness, _wanted_darkness, delta / NIGHTFALL_SECONDS)
		NightLight.apply(_darkness)
	var direction := _direction()
	if direction.is_zero_approx():
		_walked = 0.0
	else:
		_hero = _map.walk(_hero, direction * HERO_SPEED * delta)
		_walked += delta * direction.length()
		if absf(direction.x) > 0.1:
			_hero_picture = &"garlic_blue_left" if direction.x < 0.0 else &"garlic_blue_right"
	_place_hero()
	_move_horde(delta, direction)


func _unhandled_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch != null:
		if touch.pressed and _finger < 0:
			_finger = touch.index
			_drag_from = touch.position
			_drag = Vector2.ZERO
		elif not touch.pressed and touch.index == _finger:
			_finger = -1
			_drag = Vector2.ZERO
	var moved := event as InputEventScreenDrag
	if moved != null and moved.index == _finger:
		_drag = ((moved.position - _drag_from) / STICK_REACH).limit_length()


func _direction() -> Vector2:
	if _finger >= 0:
		return _drag
	return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")


func _build_world() -> void:
	var world := Node3D.new()
	world.add_child(Ground.new(_map))
	var scenery := Scenery.new(_map, LUCK_SEED)
	var things := SpriteBatch.new(SpriteSheet.new(Scenery.pictures()), scenery.items.size())
	for item: Dictionary in scenery.items:
		things.add(item.picture, item.foot)
	world.add_child(things)
	_heroes = SpriteBatch.new(SpriteSheet.new({
		&"garlic_blue_left": Outline.around(load(HERO_ART + "garlic_blue_left.png"), Color.WHITE),
		&"garlic_blue_right": Outline.around(load(HERO_ART + "garlic_blue_right.png"), Color.WHITE),
	}), 1)
	_heroes.add(_hero_picture, Vector3.ZERO)
	_heroes.bring_forward(HERO_FORWARD)
	world.add_child(_heroes)
	var kinds := EnemyKind.load_all()
	_horde = Horde.new(kinds, _map, LUCK_SEED)
	_horde_view = HordeView.new(_horde, kinds, HordeMeasure.SIZES.max())
	world.add_child(_horde_view)
	world.add_child(_camera)
	_screen.add_world(world)


func _fit(pixels: Vector2i) -> void:
	_camera.fit(pixels)
	_show_view_to_horde()


func _show_view_to_horde() -> void:
	_horde.set_view(_camera.half_width(), _camera.widening(), _camera.sight_below())


## The button says what you'll get, the text at the top what you have.
func _switch_camera() -> void:
	var is_deep := _camera.style == FieldCamera.Style.DEEP
	_camera.use_style(FieldCamera.Style.FLAT if is_deep else FieldCamera.Style.DEEP)
	_camera_button.text = "Deep" if is_deep else "Flat"
	_measure.camera_name = _camera_name()
	_show_view_to_horde()


func _camera_name() -> String:
	return "deep" if _camera.style == FieldCamera.Style.DEEP else "flat"


func _move_horde(delta: float, direction: Vector2) -> void:
	var started := Time.get_ticks_usec()
	_tick_time = minf(_tick_time + delta, Horde.TICK * MOST_TICKS)
	while _tick_time >= Horde.TICK:
		_tick_time -= Horde.TICK
		_horde.tick(_hero, direction)
	var moved := Time.get_ticks_usec()
	_horde_view.show_horde(_tick_time / Horde.TICK)
	var shown := Time.get_ticks_usec()
	_add_part(&"move", (moved - started) / 1000.0)
	_add_part(&"place", (shown - moved) / 1000.0)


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
		_stats_label.text = "%.0f fps · %d slimes · %s\nslowest %.0f ms\n%s" % [
			_stats.fps(), _horde.count, _camera_name(), _stats.slowest_ms, _stats.parts_text()]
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
	_size_buttons.move_child(_camera_button, -1)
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


## Starts the horde again from out of sight, so every size begins the same way.
func _set_horde_size(wanted: int) -> void:
	_horde.set_count(0, _hero)
	_horde.set_count(wanted, _hero)


func _place_hero() -> void:
	var foot := _camera.on_pixels(Vector3(_hero.x, 0.0, _hero.y))
	var hop := absf(sin(_walked * HOPS_PER_SECOND * PI)) * HOP_HEIGHT
	_heroes.move(0, foot + Vector3(0.0, hop, 0.0))
	_heroes.show_picture(0, _hero_picture)
	RenderingServer.global_shader_parameter_set("hero_position", foot)
	_camera.follow(foot)


func _switch_light() -> void:
	_wanted_darkness = 1.0 - _wanted_darkness
	_light_button.text = "Day" if _wanted_darkness > 0.5 else "Night"
