class_name BossFall
extends SpriteBatch
## A beaten boss: it shakes for a moment, then crumbles into its own pixels from the top down.

const SHAKE_SECONDS := 0.5
const GIANT := 128  # pixels wide
const SHAKES_PER_SECOND := 10.0

var _bursts: Bursts
var _looks: Array[Texture2D] = []
var _age: float = INF
var _place := Vector2.ZERO
var _kind: int = 0
var _crumbles: bool = false


## looks: the same pictures as the bursts have.
func _init(bursts: Bursts, looks: Array[Texture2D]) -> void:
	_bursts = bursts
	_looks = looks
	var pictures: Dictionary = {}
	for number: int in looks.size():
		if looks[number].get_width() < GIANT:  # the giant has its own way
			pictures[StringName(str(number))] = looks[number]
	super(SpriteSheet.new(pictures), 1)
	let_glow(1.0)


func begin(place: Vector2, kind: int) -> void:
	_place = place
	_kind = kind
	_age = 0.0
	_crumbles = false


func stop() -> void:
	_age = INF
	multimesh.visible_instance_count = 0


func _process(delta: float) -> void:
	if _age == INF:
		return
	_age += delta
	multimesh.visible_instance_count = 0
	if _age < SHAKE_SECONDS:
		var shake := (1.0 if fmod(_age * SHAKES_PER_SECOND, 1.0) < 0.5 else -1.0) / 16.0
		add(StringName(str(_kind)), Vector3(_place.x + shake, 0.0, _place.y))
		return
	if not _crumbles:
		_crumbles = true
		_bursts.crumble(_place, _kind)
	var gone := (_age - SHAKE_SECONDS) / Bursts.CRUMBLE_SECONDS
	if gone >= 1.0:
		stop()
		return
	var number := add(StringName(str(_kind)), Vector3(_place.x, 0.0, _place.y))
	show_lower_part(number, StringName(str(_kind)), int(gone * _looks[_kind].get_height()))
