class_name FusionShow
extends EvolutionShow
## Two weapons on the Anvil. Every tap is a blow of the hammer; the third makes them one.

const BLOWS := 3
const LAND := 0.45  # seconds until the weapons lie on the Anvil
const SWING := 0.11  # from a tap to the blow
const BACK := 0.22  # the hammer goes up again
const GLOW_AT_END := 0.85
const LAST_SECONDS := 2.3  # after the last blow
const ZOOM := 12.0  # the Anvil
const HAMMER_ZOOM := 11.0
const ANVIL := preload("res://assets/art/boss/anvil.png")
const HAMMER := preload("res://assets/art/boss/hammer.png")
const SPARKS := 18

var _blows: int = 0  # that have landed
var _swing_from: float = -1.0  # the moment of the last tap; below 0: no swing
var _hit_at: float = -9.0
var _is_done_at: float = INF
var _prompt := Label.new()


func _init(sounds: Sounds) -> void:
	super(sounds)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.add_theme_font_size_override("font_size", 64)
	_prompt.text = "Tap!"
	add_child(_prompt)


func begin(fusion: WeaponKind) -> void:
	_old = load(LevelCard.ICONS + fusion.fuses[0] + ".png")
	_charm = load(LevelCard.ICONS + fusion.fuses[1] + ".png")
	_new = load(LevelCard.ICONS + fusion.id + ".png")
	_old_white = _whitened(_old)
	_charm_white = _whitened(_charm)
	_new_white = _whitened(_new)
	_name.text = fusion.name
	_text.text = fusion.text
	_blows = 0
	_swing_from = -1.0
	_hit_at = -9.0
	_is_done_at = INF
	_cues.clear()
	_add_cue(LAND, &"thud", 1.2, 30)
	_start()


func _end() -> float:
	return _is_done_at + LAST_SECONDS


## A tap swings the hammer. While it is on its way or going up, a tap doesn't count.
func _skip() -> void:
	if _is_done_at < INF:
		if _age - _is_done_at > 0.4:
			_age = maxf(_age, _end())
	elif _age >= LAND and _swing_from < 0.0 and _age - _hit_at > BACK * 0.6:
		_swing_from = _age
		_sounds.play(&"swing", 0.8)


func _hit() -> void:
	_blows += 1
	_hit_at = _age
	_swing_from = -1.0
	_sounds.play(&"hammer", 0.8 + 0.2 * _blows)
	_sounds.buzz(40 + 25 * _blows)
	if _blows == BLOWS:
		_is_done_at = _age
		_sounds.play(&"evolve")


func _show_moment() -> void:
	if _swing_from >= 0.0 and _age - _swing_from >= SWING:
		_hit()
	color = Color(0.05, 0.03, 0.04, minf(0.97, _age / 0.2))
	_place_texts(_age - _is_done_at - 0.3)
	_prompt.visible = _is_done_at == INF and _age > LAND
	_prompt.size = Vector2(size.x, 90.0)
	_prompt.pivot_offset = _prompt.size / 2.0
	_prompt.position = Vector2(0.0, _middle().y + 330.0)
	_prompt.scale = Vector2.ONE * (1.0 + 0.08 * sin(_age * 9.0))


func _draw_stage() -> void:
	var middle := _middle()
	if _is_done_at < INF:
		_draw_new(middle, _age - _is_done_at)
		return
	var since := _age - _hit_at
	var shake := Vector2(sin(_age * 90.0), cos(_age * 70.0)) * (6.0 + 5.0 * _blows) * maxf(0.0, 1.0 - since / 0.2) * Settings.shake_part()
	var top := middle + Vector2(0.0, 60.0) + shake  # of the Anvil
	var heat := GLOW_AT_END * _blows / BLOWS
	if _blows > 0:
		_draw_rays(top, 420.0 * _blows, Color(1.0, 0.6, 0.2, 0.09 * _blows))
	var anvil := ANVIL.get_size() * ZOOM
	_stage.draw_texture_rect(ANVIL, Rect2(top - Vector2(anvil.x * 0.52, ZOOM), anvil), false)
	# They fall onto it, one from each side, and every blow presses them closer together and flatter.
	var fall := clampf(_age / LAND, 0.0, 1.0)
	var flat := 1.0 - 0.14 * _blows - 0.25 * maxf(0.0, 1.0 - since / 0.12)
	var drawn := Vector2(170.0 * (1.0 + (1.0 - flat) * 0.5), 170.0 * flat)
	for side: int in [-1, 1]:
		var at := top + Vector2(side * (92.0 - 30.0 * _blows), -drawn.y / 2.0 + 6.0)
		at += Vector2(side * 380.0, -520.0) * (1.0 - fall * fall) * float(fall < 1.0)
		_draw_picture(_old if side < 0 else _charm, at, drawn, 1.0)
		_draw_picture(_old_white if side < 0 else _charm_white, at, drawn, maxf(heat * 0.7, 1.0 - since / 0.15))
	_draw_sparks(top - Vector2(0.0, 60.0), since)
	if _age > LAND:
		_draw_hammer(top + Vector2(0.0, -drawn.y))
		for number: int in BLOWS:
			_stage.draw_rect(Rect2(middle + Vector2((number - 1) * 60.0 - 16.0, 450.0), Vector2.ONE * 32.0),
				GOLD if number < _blows else Color(1.0, 1.0, 1.0, 0.25))


## It turns round the end of its handle, to the right of the Anvil.
func _draw_hammer(hits: Vector2) -> void:
	var up := deg_to_rad(-12.0)
	var level := deg_to_rad(-90.0)
	var turn := up
	if _swing_from >= 0.0:
		var part := clampf((_age - _swing_from) / SWING, 0.0, 1.0)
		turn = lerpf(up, level, part * part)
	elif _age - _hit_at < BACK:
		turn = lerpf(level, up, ease((_age - _hit_at) / BACK, 0.5))
	var drawn := HAMMER.get_size() * HAMMER_ZOOM
	var long := drawn.y - 6.0 * HAMMER_ZOOM  # from the end of the handle to the middle of the head
	_stage.draw_set_transform(hits + Vector2(long, -4.0 * HAMMER_ZOOM), turn)
	_stage.draw_texture_rect(HAMMER, Rect2(Vector2(-drawn.x / 2.0, -drawn.y), drawn), false)
	_stage.draw_set_transform(Vector2.ZERO)


func _draw_sparks(from: Vector2, since: float) -> void:
	if since > 0.6:
		return
	for number: int in SPARKS:
		var way := Vector2.from_angle(-PI * (0.08 + 0.84 * fmod(number * 0.618, 1.0)))
		var at := from + way * (500.0 + 500.0 * fmod(number * 0.7549, 1.0)) * since + Vector2(0.0, 1100.0 * since * since)
		_stage.draw_rect(Rect2(at, Vector2.ONE * (14.0 - 14.0 * since)), Color(1.0, 0.85 - 0.6 * since, 0.35, 1.0 - since / 0.6))
