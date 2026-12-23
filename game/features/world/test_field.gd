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
const HIT_PUSH_REACH := 2.5  # metres; a hit pushes the slimes away, so you can escape
const HIT_PUSH := 0.9

@onready var _screen: RetroScreen = %RetroScreen
@onready var _steering: Steering = %Steering
@onready var _version: Label = %Version
@onready var _light_button: Button = %LightButton
@onready var _back_button: Button = %BackButton
@onready var _stats_label: Label = %Stats
@onready var _foe_button: Button = %FoeButton
@onready var _weapon_button: Button = %WeaponButton
@onready var _chest_button: Button = %ChestButton
@onready var _clock: Label = %Clock
@onready var _new_night_button: Button = %NewNightButton
@onready var _minute_button: Button = %MinuteButton
@onready var _level_button: Button = %LevelButton
@onready var _sound_button: Button = %SoundButton
@onready var _night_end: NightEnd = %NightEnd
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
var _sounds := Sounds.new()
var _level_up: LevelUp
var _cloves := Cloves.new()
var _clove_view := CloveView.new(_cloves)
var _arsenal := Arsenal.new()
var _health := Health.new()
var _level_healed: int = 1  # health was given for the levels up to this one
var _health_bar := HealthBar.new(_camera)
var _flock_warning := FlockWarning.new(_camera)
var _chests := Chests.new()
var _chest_view := ChestView.new()
var _chest_pointer := ChestPointer.new(_camera)
var _chest_show := ChestShow.new(_sounds)
var _evolution_show := EvolutionShow.new(_sounds)
var _evolve_hint := EvolveHint.new()
var _chests_tried: int = 0
var _foes_called: int = 0
var _bursts: Bursts
var _hero_look: int = 0  # the number of the hero's picture in _bursts
var _killed: int = 0
var _tick_time: float = 0.0
var _last_frame_usec: int = 0
var _stats := FrameStats.new()
var _measure := HordeMeasure.new()


func _ready() -> void:
	_map = GroundMap.from_file(PLACE)
	for problem: String in _map.errors:
		push_error("%s: %s" % [PLACE, problem])
	add_child(_sounds)
	_level_up = LevelUp.new(%LevelCards, %LevelBar, %Level, _sounds)
	add_child(_level_up)
	_level_up.build_changed.connect(_use_build)
	_level_up.stopped.connect(_steering.release)  # the finger may be lifted while the game stands still
	_level_up.went_on.connect(func() -> void:
		_last_frame_usec = 0  # choosing isn't a slow frame
		_health.heal(Health.LEVEL_HEAL * (_level_up.build.level - _level_healed))
		_level_healed = _level_up.build.level
		_health.keep_safe(Health.LEVEL_SAFE_SECONDS))
	add_child(_chest_show)
	add_child(_evolution_show)
	_evolution_show.finished.connect(_chest_show.go_on)
	%Stats.add_sibling(_evolve_hint)
	_chest_show.finished.connect(func() -> void:
		_use_build()
		_sounds.play(&"power")
		_level_up.go_on())
	_night_end.again.connect(_begin_night)
	_night_end.left.connect(_leave)
	_build_world()
	_version.text = BootScreen.version_text()
	_light_button.pressed.connect(_switch_light)
	_back_button.pressed.connect(_leave)
	_screen.resized_world.connect(_fit)
	_fit(_screen.world_size())
	NightLight.apply(_darkness)
	_follow_hero()
	_set_up_horde_buttons()
	_begin_night()


func _process(delta: float) -> void:
	_count_frame()
	if _darkness != _wanted_darkness:
		_darkness = move_toward(_darkness, _wanted_darkness, delta / NIGHTFALL_SECONDS)
		NightLight.apply(_darkness)
	if _health.left > 0:
		_hero.walk(_steering.direction(), delta)
	_follow_hero()
	_move_horde(delta)


func _leave() -> void:
	get_tree().change_scene_to_file(BOOT_SCENE)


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
	world.add_child(_chest_view)
	world.add_child(_arsenal)
	_arsenal.struck.connect(func(sound: StringName) -> void: _sounds.play(sound, randf_range(0.9, 1.1)))
	_arsenal.healed.connect(func(health: int) -> void: _health.heal(health))
	_level_up.add_to_world(world, _hero, _horde)
	world.add_child(_camera)
	var looks: Array[Texture2D] = []
	for kind: EnemyKind in kinds:
		looks.append(load(HordeView.ART + kind.pictures[0] + ".png"))
	_hero_look = looks.size()
	looks.append(load(Hero.ART + "garlic_blue_left.png"))
	_bursts = Bursts.new(looks)
	var numbers := DamageNumbers.new(_camera)
	world.add_child(_bursts)
	world.add_child(_health_bar)
	world.add_child(numbers)
	world.add_child(_flock_warning)
	world.add_child(_chest_pointer)
	_horde.hurt.connect(numbers.add)
	_horde.died.connect(func(place: Vector2, kind: int) -> void:
		_killed += 1
		_bursts.add_dead(place, kind)
		_cloves.drop(place, kinds[kind].cloves, _hero.place)
		if kinds[kind].has_chest:
			_chests.drop(place))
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
		if _health.left > 0:
			_arsenal.tick(_horde, _hero.place)
			_touch_hero()
		_look_for_chest()
		_gather(_cloves.tick(_hero.place, _level_up.build.boost(&"pickup")))
	var moved := Time.get_ticks_usec()
	_clock.text = _waves.clock_text() if _waves != null else ""
	_horde_view.show_horde(_tick_time / Horde.TICK)
	_clove_view.show_cloves(_tick_time / Horde.TICK)
	_chest_view.show_chests()
	_flock_warning.follow(_hero.foot())
	_chest_pointer.follow(_hero.foot())
	_health_bar.show_health(_hero.foot(), _health.part())
	_arsenal.show_weapons(_hero.foot(), _tick_time / Horde.TICK)
	var shown := Time.get_ticks_usec()
	_add_part(&"move", (moved - started) / 1000.0)
	_add_part(&"place", (shown - moved) / 1000.0)


## Slimes hurt by touching. Not in a test crowd: there the hero has to stay for the measuring.
func _touch_hero() -> void:
	_health.tick()
	if _waves == null or _health.is_safe() or _level_up.is_busy():
		return
	if not _health.hurt(_horde.touch_damage(_hero.place)):
		return
	_horde.push_back(_hero.place, HIT_PUSH_REACH, HIT_PUSH)
	_hero.blink(Health.SAFE_SECONDS)
	_sounds.buzz(40)
	if _health.left > 0:
		_sounds.play(&"hurt")
		return
	_hero.hide()
	_arsenal.hide()
	_bursts.add_dead(_hero.place, _hero_look)
	_sounds.play(&"fall")
	_steering.release()
	_night_end.begin(_waves.clock_text(), _killed, _level_up.build)


func _gather(worth: int) -> void:
	if worth > 0 and _waves != null and _health.left > 0:  # no cards in a test crowd: they would stop the measuring
		_level_up.gather(worth)


## Walking over a chest opens it. During a level-up it waits.
func _look_for_chest() -> void:
	if _health.left <= 0 or _level_up.is_busy() or _chest_show.visible:
		return
	var chest := _chests.tick(_hero.place)
	if chest == null:
		return
	var build := _level_up.build
	var evolved := build.evolve()  # always first, on top of the rest
	var upgrades := build.improve(chest.items)
	var gold := _chests.gold_in(chest.items, upgrades.size())
	if evolved != null:
		upgrades.push_front(evolved)
		_chest_show.evolving.connect(func() -> void: _evolution_show.begin(build.weapon(evolved.id)), CONNECT_ONE_SHOT)
	build.gold += gold
	_level_up.stand_still()
	_chest_show.begin(chest.items, upgrades, gold)


func _use_build() -> void:
	_arsenal.use(_level_up.build.weapons())
	_hero.speed = Hero.SPEED * _level_up.build.boost(&"walking")
	if _evolve_hint.show_ready(_level_up.build.ready_to_evolve()):
		_sounds.play(&"item", 1.5)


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
		_stats_label.text = "%.0f fps · %d enemies\nslowest %.0f ms · %d killed\n%s" % [
			_stats.fps(), _horde.count, _stats.slowest_ms, _killed, _stats.parts_text()]
		if _measure.is_running():
			_stats_label.text += "\n" + _measure.progress()
		_stats.clear()


func _add_part(part: StringName, milliseconds: float) -> void:
	_stats.add_part(part, milliseconds)
	if _measure.is_running():
		_measure.stats.add_part(part, milliseconds)


func _set_up_horde_buttons() -> void:
	_foe_button.pressed.connect(_call_foe)
	_weapon_button.pressed.connect(_give_weapon)
	_chest_button.pressed.connect(_drop_chest)
	_sound_button.pressed.connect(func() -> void:
		_sounds.is_on = not _sounds.is_on
		_sound_button.text = "Mute" if _sounds.is_on else "Sound")
	_new_night_button.pressed.connect(_begin_night)
	_minute_button.pressed.connect(func() -> void:
		if _waves != null:
			_waves.seconds += 60.0)
	_level_button.pressed.connect(func() -> void:
		var build := _level_up.build
		_gather(ceili((build.needed() - build.gathered) / build.boost(&"cloves"))))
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


## Calls the new enemies in turn: a flock that flies over, one that stays, a ghoul, and a slime king.
func _call_foe() -> void:
	if _waves == null:
		return
	if _foes_called % 4 < 2:
		_waves.flocks.call_flock(_foes_called % 4 == 1)
	else:
		var kinds := EnemyKind.load_all()
		var foe := EnemyKind.find(kinds, &"ghoul" if _foes_called % 4 == 2 else &"slime_king")
		_horde.add(foe, roundi(kinds[foe].health * _waves.health_part()), _hero.place, _hero.heading)
	_foes_called += 1


## A chest beside the hero, with one, three and five upgrades in turn.
func _drop_chest() -> void:
	if _waves == null:
		return
	_chests.drop(_hero.place + Vector2(2.5, 0.0), [1, 3, 5][_chests_tried % 3])
	_chests_tried += 1


## The next weapon the hero doesn't have yet, to try it right away. After that, each tap makes one ready to
## evolve in the next chest.
func _give_weapon() -> void:
	var build := _level_up.build
	var kinds := WeaponKind.load_all()
	for kind: WeaponKind in kinds:
		var evolution := build.evolution_of(kind.id)
		if kind.evolves_from == &"" and build.level_of(kind.id) == 0 and (evolution == null or build.level_of(evolution.id) == 0):
			build.choose(kind.id)
			_use_build()
			return
	for kind: WeaponKind in kinds:
		if kind.evolves_from == &"" or build.level_of(kind.id) > 0 or kind.evolves_from in build.ready_to_evolve():
			continue
		while build.level_of(kind.evolves_from) < build.weapon(kind.evolves_from).most_levels():
			build.choose(kind.evolves_from)
		if build.level_of(kind.needs) == 0:
			build.choose(kind.needs)
		_use_build()
		return


func _begin_night() -> void:
	_measure.stop()
	_start_over()
	_waves = Waves.from_file(WAVES, EnemyKind.load_all(), randi())
	_waves.flocks.coming.connect(func(way: Vector2) -> void:
		_flock_warning.warn(way)
		_sounds.play(&"squeak", randf_range(0.95, 1.05)))


func _start_over() -> void:
	_night_end.stop()
	_flock_warning.clear()
	_chest_show.stop()
	_evolution_show.stop()
	_chests = Chests.new(randi())
	_chest_view.use(_chests)
	_chest_pointer.use(_chests)
	_health = Health.new()
	_level_healed = 1
	_hero.start_over()
	_arsenal.show()
	_last_frame_usec = 0
	_killed = 0
	_horde.clear()
	_cloves.clear()
	_level_up.start_over(Build.new(randi()))


## Starts the horde again from out of sight, so every size begins the same way.
func _set_horde_size(wanted: int) -> void:
	_waves = null
	_start_over()
	_horde.set_count(wanted, _hero.place)


func _follow_hero() -> void:
	RenderingServer.global_shader_parameter_set("hero_position", _hero.foot())
	_camera.follow(_hero.foot())


func _switch_light() -> void:
	_wanted_darkness = 1.0 - _wanted_darkness
	_light_button.text = "Day" if _wanted_darkness > 0.5 else "Night"
