class_name TestField
extends Control
## Milestone 0's test field: a patch of Greenwood to look at and walk round in.

const PLACE := "res://data/places/greenwood.json"
const BOOT_SCENE := "res://features/menus/boot.tscn"
const HERO_ART := "res://assets/art/heroes/"
const HERO_SPEED := 4.0  # metres per second
const STICK_REACH := 60.0  # how far to drag for full speed
const HOPS_PER_SECOND := 3.0
const HOP_HEIGHT := 0.16
const NIGHTFALL_SECONDS := 4.0
const LUCK_SEED := 4242

@onready var _screen: RetroScreen = %RetroScreen
@onready var _version: Label = %Version
@onready var _light_button: Button = %LightButton
@onready var _back_button: Button = %BackButton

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


func _ready() -> void:
	_map = GroundMap.from_file(PLACE)
	for problem: String in _map.errors:
		push_error("%s: %s" % [PLACE, problem])
	_build_world()
	_hero = Vector2(_map.start) + Vector2(0.5, 0.5)
	_version.text = BootScreen.version_text()
	_light_button.pressed.connect(_switch_light)
	_back_button.pressed.connect(func() -> void: get_tree().change_scene_to_file(BOOT_SCENE))
	_screen.resized_world.connect(_camera.fit)
	_camera.fit(_screen.world_size())
	NightLight.apply(_darkness)
	_place_hero()


func _process(delta: float) -> void:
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
		&"garlic_blue_left": load(HERO_ART + "garlic_blue_left.png"),
		&"garlic_blue_right": load(HERO_ART + "garlic_blue_right.png"),
	}), 1)
	_heroes.add(_hero_picture, Vector3.ZERO)
	world.add_child(_heroes)
	world.add_child(_camera)
	_screen.add_world(world)


func _place_hero() -> void:
	var foot := Vector3(_hero.x, 0.0, _hero.y)
	var hop := absf(sin(_walked * HOPS_PER_SECOND * PI)) * HOP_HEIGHT
	_heroes.move(0, foot + Vector3(0.0, hop, 0.0))
	_heroes.show_picture(0, _hero_picture)
	RenderingServer.global_shader_parameter_set("hero_position", foot)
	_camera.follow(foot)


func _switch_light() -> void:
	_wanted_darkness = 1.0 - _wanted_darkness
	_light_button.text = "To day" if _wanted_darkness > 0.5 else "To night"
