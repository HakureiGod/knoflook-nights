class_name LanternView
extends SpriteBatch
## The lantern of the Gravekeeper: it circles round him and lights the floor. When he sinks away it waits, dimly,
## and when he falls it crumbles with him.

const PICTURE := "res://assets/art/dungeon/soul_lantern.png"
const NAME := &"lantern"
const ROUND := Vector2(2.1, 0.8)  # metres: mostly beside him, so it hides neither him nor his souls
const ROUND_SECONDS := 5.0
const HEIGHT := 1.5  # metres
const BOB := 0.14
const BOBS_PER_SECOND := 0.6
const FOLLOWS := 3.5  # how quickly it comes after him
const DIM := 0.4  # while he is away
const LIGHT_UP := 0.5  # seconds
const FLICKER := 0.1

var light: float = 0.0  ## 0 to 1
var place := Vector3.ZERO  ## its foot; it floats

var _bursts: Bursts
var _look: int  # the number of its picture in the bursts
var _is_there: bool = false
var _middle := Vector2.ZERO  # what it circles round
var _seconds: float = 0.0
var _falls: float = INF  # seconds since he was beaten
var _crumbles: bool = false
var _tall: int  # pixels


func _init(bursts: Bursts, look: int) -> void:
	_bursts = bursts
	_look = look
	var picture: Texture2D = load(PICTURE)
	_tall = picture.get_height()
	super(SpriteSheet.new({NAME: picture}), 1)
	let_glow(1.0)


## Call it once a frame while he lives. keeper: where he is, or Vector2.INF while he is in the floor.
func circle(keeper: Vector2, delta: float) -> void:
	if not _is_there:
		if keeper == Vector2.INF:
			return
		_is_there = true
		_falls = INF
		_middle = keeper
		_seconds = 0.0
		light = 0.0
	_seconds += delta
	if keeper != Vector2.INF:
		_middle = _middle.lerp(keeper, 1.0 - exp(-FOLLOWS * delta))
	var wanted := DIM if keeper == Vector2.INF else 1.0
	light = move_toward(light, wanted, delta / LIGHT_UP)
	var turn := _seconds / ROUND_SECONDS * TAU
	place = Vector3(_middle.x + cos(turn) * ROUND.x, HEIGHT + sin(_seconds * BOBS_PER_SECOND * TAU) * BOB,
		_middle.y + sin(turn) * ROUND.y)
	multimesh.visible_instance_count = 0
	add(NAME, place)


func fall() -> void:
	if _is_there and _falls == INF:
		_falls = 0.0
		_crumbles = false


func stop() -> void:
	_is_there = false
	_falls = INF
	light = 0.0
	multimesh.visible_instance_count = 0


## As it is now: it flickers a little.
func shine() -> float:
	return light * (1.0 - FLICKER * (0.5 + 0.5 * sin(_seconds * 9.0) * sin(_seconds * 3.7)))


## It shakes and crumbles at the same moments as he does.
func _process(delta: float) -> void:
	if _falls == INF:
		return
	_falls += delta
	_seconds += delta
	multimesh.visible_instance_count = 0
	if _falls < BossFall.SHAKE_SECONDS:
		var shake := (1.0 if fmod(_falls * BossFall.SHAKES_PER_SECOND, 1.0) < 0.5 else -1.0) / 16.0
		light = 0.3 if shake > 0.0 else 0.6  # it gutters
		add(NAME, place + Vector3(shake, 0.0, 0.0))
		return
	if not _crumbles:
		_crumbles = true
		_bursts.crumble(Vector2(place.x, place.z), _look, -place.y * 16.0)
	var gone := (_falls - BossFall.SHAKE_SECONDS) / Bursts.CRUMBLE_SECONDS
	if gone >= 1.0:
		stop()
		return
	light = 0.6 * (1.0 - gone)
	show_lower_part(add(NAME, place), NAME, int(gone * _tall))
