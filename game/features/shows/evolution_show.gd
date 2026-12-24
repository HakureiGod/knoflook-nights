class_name EvolutionShow
extends TimedShow
## A weapon evolves: it turns with its charm into a white shape, faster and faster, and bursts into its new
## form. The first time in full, after that a shorter one. A tap skips to the new form, another one ends it.

const MEET := 0.95  # the charm has flown into the weapon; all these moments in seconds
const BURST := 2.2
const TEXT := 2.5
const END := 4.0
const SHORT_FROM := 1.4  # the shorter show begins here
const SHORT_END := 3.4
const PICTURE := 288.0
const CHARM := 144.0
const SPINS := 7.0
const MOTES := 26
const GOLD := Color("ffd541")

static var seen: Dictionary = {}  # evolutions shown before, since the game was started

var _is_short: bool = false
var _old: Texture2D
var _charm: Texture2D
var _new: Texture2D
var _old_white: Texture2D
var _new_white: Texture2D
var _charm_white: Texture2D  # only for a fusion
var _name := Label.new()
var _text := Label.new()


func _init(sounds: Sounds) -> void:
	super(sounds)
	for one: Label in [_name, _text]:
		one.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		one.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		one.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(one)
	_name.add_theme_font_size_override("font_size", 56)
	_name.add_theme_color_override("font_color", GOLD)
	_text.add_theme_font_size_override("font_size", 34)


func begin(evolution: WeaponKind) -> void:
	_is_short = seen.has(evolution.id)
	seen[evolution.id] = true
	_old = load(LevelCard.ICONS + evolution.evolves_from + ".png")
	_charm = load(LevelCard.ICONS + evolution.needs + ".png")
	_new = load(LevelCard.ICONS + evolution.id + ".png")
	_old_white = _whitened(_old)
	_new_white = _whitened(_new)
	_name.text = evolution.name
	_text.text = evolution.text
	_cues.clear()
	_add_cue(0.25, &"swing", 0.8, 0)
	_add_cue(MEET - 0.05, &"gather", 1.0, 20)
	if _is_short:
		_add_cue(SHORT_FROM, &"gather", 1.5, 20)
	_add_cue(BURST, &"evolve", 1.0, 90)
	_start(SHORT_FROM if _is_short else 0.0)


func _end() -> float:
	return SHORT_END if _is_short else END


func _skip() -> void:
	if _age < BURST:
		_cues.clear()
		_sounds.play(&"evolve")
		_sounds.buzz(90)
		_age = BURST
	else:
		_age = maxf(_age, _end())


func _show_moment() -> void:
	color = Color(0.03, 0.03, 0.07, 1.0 if _is_short else minf(1.0, _age / 0.25))
	_place_texts(_age - TEXT)


## The name and what it does, this many seconds after they begin to appear.
func _place_texts(since: float) -> void:
	var shown := clampf(since / 0.2, 0.0, 1.0)
	_name.modulate.a = shown
	_text.modulate.a = clampf((since - 0.2) / 0.2, 0.0, 1.0)
	_name.size = Vector2(size.x - 60.0, 90.0)
	_name.position = Vector2(30.0, _middle().y + PICTURE * 0.72 + 30.0 * (1.0 - shown))
	_text.size = Vector2(size.x - 120.0, 100.0)
	_text.position = Vector2(60.0, _middle().y + PICTURE * 0.72 + 105.0)


func _middle() -> Vector2:
	return Vector2(size.x / 2.0, size.y * 0.42)


func _draw_stage() -> void:
	var middle := _middle()
	if _age < BURST:
		var part := clampf((_age - MEET) / (BURST - MEET), 0.0, 1.0)
		if part > 0.0:
			_draw_rays(middle, 900.0 * part * part, Color(GOLD, 0.07 + 0.1 * part))
			_draw_motes(middle, part)
		var turn := cos(TAU * SPINS * part * part)  # faster and faster
		var bump := 1.0 + 0.25 * maxf(0.0, 1.0 - absf(_age - MEET) / 0.12)
		var drawn := Vector2(maxf(0.08, absf(turn)), 1.0) * PICTURE * bump * minf(1.0, _age / 0.3) * (1.0 - 0.25 * part)
		_draw_picture(_old, middle, drawn, 1.0)
		_draw_picture(_old_white, middle, drawn, clampf(part * 2.5, 0.0, 1.0))
		if _age < MEET:
			var fly := clampf((_age - 0.3) / (MEET - 0.3), 0.0, 1.0)
			var from := middle + Vector2(size.x * 0.75, -260.0)
			_draw_picture(_charm, from.lerp(middle, fly * fly), Vector2.ONE * CHARM * lerpf(1.2, 0.6, fly), 1.0)
		return
	_draw_new(middle, _age - BURST)


## The new weapon, this many seconds after it burst out.
func _draw_new(middle: Vector2, since: float) -> void:
	var pop := ease(minf(1.0, since / 0.3), 0.3)
	_draw_rays(middle, 1400.0 * pop, Color(GOLD, 0.2))
	var ring := since / 0.6
	if ring < 1.0:
		_stage.draw_arc(middle, 900.0 * ease(ring, 0.4), 0.0, TAU, 48, Color(1.0, 0.95, 0.75, 1.0 - ring), 26.0 * (1.0 - ring) + 2.0)
	_draw_bits(middle, since)
	var size_now := PICTURE * (1.25 * pop + 0.3 * sin(minf(1.0, since / 0.35) * PI)) + sin(_age * 4.0) * 5.0
	_draw_picture(_new, middle, Vector2.ONE * size_now, 1.0)
	_draw_picture(_new_white, middle, Vector2.ONE * size_now, clampf(1.0 - since / 0.4, 0.0, 1.0))
	var flash := 1.0 - since / 0.3
	if flash > 0.0 and Settings.flashes:
		_stage.draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.98, 0.9, 0.85 * flash))


func _draw_picture(picture: Texture2D, middle: Vector2, drawn: Vector2, strength: float) -> void:
	if strength > 0.0:
		_stage.draw_texture_rect(picture, Rect2(middle - drawn / 2.0, drawn), false, Color(1.0, 1.0, 1.0, strength))


## Light that is pulled into the weapon, more and more of it.
func _draw_motes(middle: Vector2, part: float) -> void:
	for number: int in MOTES:
		var along := fmod(number * 0.618 + _age * 1.6, 1.0)
		if number > MOTES * (part + 0.2):
			continue
		var away := Vector2.from_angle(number * 2.4 + along * 0.8) * lerpf(460.0, 40.0, along * along)
		var side := 6.0 + 8.0 * along
		_stage.draw_rect(Rect2(middle + away - Vector2.ONE * side / 2.0, Vector2.ONE * side), Color(GOLD, along))


func _draw_bits(middle: Vector2, since: float) -> void:
	if since > 0.9:
		return
	for number: int in MOTES:
		var way := Vector2.from_angle(number * 2.4) * (500.0 + 300.0 * fmod(number * 0.7549, 1.0))
		var at := middle + way * since + Vector2(0.0, 700.0 * since * since)
		_stage.draw_rect(Rect2(at, Vector2.ONE * 12.0), Color(GOLD, 1.0 - since / 0.9))


static func _whitened(picture: Texture2D) -> ImageTexture:
	var image := picture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, image.get_pixel(x, y).a))
	return ImageTexture.create_from_image(image)
