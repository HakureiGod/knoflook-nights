class_name ChestShow
extends TimedShow
## Opening a chest, while the game stands still. It lands and shakes three times, and each time its light may become a
## better one: white, blue, gold. It draws everything in, holds its breath and bursts open. The upgrades fly out one by
## one, each a wheel of icons that stops with a knock on a higher note. A tap skips to the end, another one closes it; it
## also closes by itself.

## The chest is open and there is an evolution in it: show that first, then call go_on().
signal evolving

const ART := "res://assets/art/chests/"
const LAND := 0.28  # all these moments in seconds
const SHAKES: Array[float] = [0.5, 0.88, 1.26]
const SHAKE_SECONDS := 0.32
const CHARGE := 1.58  # everything is drawn in
const HUSH := 1.93
const OPEN := 2.02
const FIRST_ITEM := 2.2
const NEXT_ITEM := 0.44
const RISE_SECONDS := 0.24
const LOCK := 0.42  # after it began to rise, the wheel stops
const WHEEL_STEP := 0.055  # one icon of the wheel
const PUNCH_SECONDS := 0.3
const STAY := 1.6  # after the last item
const STAY_PER_ITEM := 0.12
const EVOLVES := 2.2  # the open chest waits here while a weapon evolves

const DIM := 0.82
const PIXEL := 12.0  # the chest's own pixels on the screen
const FOOT := 250.0  # the chest stands this far above the bottom
const LID_UP := 9.0  # chest pixels
const COINS: Dictionary = {1: 14, 3: 34, 5: 64}
const COIN_PIXEL := 6.0
const COIN_GRAVITY := 2300.0
const ROW := Vector2(690.0, 172.0)
const ROW_GAP := 14.0
const TITLE_HEIGHT := 120.0
const TITLES: Dictionary = {3: "Lucky!", 5: "Jackpot!"}
const STEPS: Array[int] = [1, 3, 5]  # how the light climbs
const LIGHTS: Dictionary = {1: Color("f4f6ff"), 3: Color("5cb4ff"), 5: Color("ffd541")}
const NOTES: Array[int] = [0, 4, 7, 12, 16]  # half steps: each item sounds higher

var _items: int = 0
var _gold: int = 0
var _light := Color.WHITE  # in the end
var _best: int = 1  # which of LIGHTS that is
var _wheel: Array[Texture2D] = []  # what turns before an upgrade shows
var _pushed := Vector2.ZERO  # the whole picture shakes
var _title := Label.new()
var _will_evolve: bool = false
var _rows: Array[Control] = []
var _gold_label := Label.new()
var _chest: Texture2D
var _lid: Texture2D
var _body: Texture2D
var _coin: Texture2D = load(ART + "coin.png")


func _init(sounds: Sounds) -> void:
	super(sounds)
	_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gold_label.add_theme_font_size_override("font_size", 52)
	_gold_label.add_theme_color_override("font_color", LevelCard.GOLD)
	_gold_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_gold_label)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 92)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	for kind: WeaponKind in WeaponKind.load_all():
		_wheel.append(load(LevelCard.ICONS + kind.id + ".png"))


## upgrades: what the hero got. items: how many it promised, which also sets the light's colour.
func begin(items: int, upgrades: Array[Build.Card], gold: int, is_golden: bool = false) -> void:
	_items = items
	var look := ART + ("golden_" if is_golden else "")
	_chest = load(look + "chest.png")
	_lid = load(look + "chest_lid.png")
	_body = load(look + "chest_open.png")
	_gold = gold
	_best = items
	_will_evolve = not upgrades.is_empty() and upgrades[0].is_evolution
	if _will_evolve or is_golden:
		_best = 5
	_light = LIGHTS[_best]
	_title.text = TITLES.get(upgrades.size() if not _will_evolve else 0, "")
	_title.add_theme_color_override("font_color", _light)
	for old: Control in _rows:
		old.queue_free()
	_rows.clear()
	for card: Build.Card in upgrades:
		var row := _make_row(card)
		add_child(row)
		_rows.append(row)
	_plan_cues()
	_start()


func go_on() -> void:
	_is_held = false


## When the last upgrade has risen.
static func complete_at(upgrades: int) -> float:
	return FIRST_ITEM + maxi(0, upgrades - 1) * NEXT_ITEM + LOCK


static func ends_at(upgrades: int) -> float:
	return complete_at(upgrades) + STAY + STAY_PER_ITEM * upgrades


func _plan_cues() -> void:
	_cues.clear()
	_add_cue(LAND, &"thud", 1.0, 35)
	for number: int in SHAKES.size():
		_add_cue(SHAKES[number], &"rattle", 1.0 + 0.15 * number, 15 + 10 * number)
		if _climbs(number):
			_add_cue(SHAKES[number], &"brighter", 1.0 + 0.2 * number, 40)
	_add_cue(CHARGE, &"suck", 1.0, 0)
	_add_cue(OPEN, &"burst", 1.0, 90)
	for number: int in _rows.size():
		var at := FIRST_ITEM + number * NEXT_ITEM
		for step: int in range(1, int(LOCK / WHEEL_STEP), 3):  # not all of them, or they push out the longer sounds
			_add_cue(at + step * WHEEL_STEP, &"tick", 0.9 + 0.05 * step, 0)
		_add_cue(at + LOCK, &"prize", _note(number), 30)
	if _title.text != "":
		_add_cue(complete_at(_rows.size()) + 0.12, &"jackpot", 1.0 if _best == 5 else 0.9, 70)
	_cues.sort_custom(func(one: Dictionary, other: Dictionary) -> bool: return one.at < other.at)


## Whether the light becomes a better one with this shake.
func _climbs(number: int) -> bool:
	return number > 0 and STEPS[number] <= _best


## The light so far: only the last shake tells what it will be.
func _light_now() -> Color:
	var light: Color = LIGHTS[1]
	for number: int in range(1, STEPS.size()):
		if _climbs(number):
			light = light.lerp(LIGHTS[STEPS[number]], clampf((_age - SHAKES[number]) / 0.12, 0.0, 1.0))
	return light


func _note(number: int) -> float:
	return pow(2.0, NOTES[clampi(number, 0, NOTES.size() - 1)] / 12.0)


func _end() -> float:
	return ends_at(_rows.size())


func _skip() -> void:
	var complete := complete_at(_rows.size())
	if _will_evolve:
		_age = maxf(_age, OPEN)
		_cues = _cues.filter(func(cue: Dictionary) -> bool: return cue.at >= OPEN)
	elif _age < complete:
		if _age < OPEN:
			_sounds.play(&"burst")
		_sounds.play(&"prize", _note(_rows.size() - 1))
		_sounds.buzz(60)
		_cues = _cues.filter(func(cue: Dictionary) -> bool: return cue.at > complete)  # the title still comes
		_age = complete
	else:
		_age = maxf(_age, _end())


func _show_moment() -> void:
	if _will_evolve and _age >= EVOLVES:
		_will_evolve = false
		_age = EVOLVES
		_is_held = true
		evolving.emit()
	color = Color(0.04, 0.07, 0.09, lerpf(DIM, 0.94, clampf((_age - CHARGE) / 0.3, 0.0, 1.0) * float(_age < OPEN)) * clampf(_age / 0.15, 0.0, 1.0))
	_pushed = _push()
	_stage.position = _pushed
	var mouth := _foot() - Vector2(0.0, _body.get_height() * PIXEL)
	var bottom := mouth.y - LID_UP * PIXEL - 60.0
	var above := 40.0 + (TITLE_HEIGHT if _title.text != "" else 0.0)
	var fit := minf(1.0, (bottom - above) / (_rows.size() * (ROW.y + ROW_GAP)))  # six on a short screen are smaller
	var top := bottom - _rows.size() * (ROW.y + ROW_GAP) * fit
	for number: int in _rows.size():
		var row := _rows[number]
		var since := _age - FIRST_ITEM - number * NEXT_ITEM
		var part := clampf(since / RISE_SECONDS, 0.0, 1.0)
		var place := Vector2((size.x - ROW.x) / 2.0, top + (number * (ROW.y + ROW_GAP) - ROW.y / 2.0) * fit + ROW.y / 2.0 * (2.0 * fit - 1.0))
		row.visible = part > 0.0
		var punch := _fading(since - LOCK, PUNCH_SECONDS)
		var wave := _fading(absf(_age - complete_at(_rows.size()) - 0.2 - 0.07 * number), 0.16) if _title.text != "" else 0.0
		row.scale = Vector2.ONE * lerpf(0.15, fit, ease(part, 0.35)) * (1.0 + 0.13 * punch * punch + 0.05 * wave)
		row.position = (mouth - ROW / 2.0).lerp(place, ease(part, 0.35)) + Vector2(0.0, -40.0 * sin(part * PI)) + _pushed
		_turn_wheel(row, since, number)
	var called := clampf((_age - complete_at(_rows.size()) - 0.12) / 0.22, 0.0, 1.0)
	_title.visible = _title.text != "" and called > 0.0
	_title.size = Vector2(size.x, TITLE_HEIGHT)
	_title.pivot_offset = _title.size / 2.0
	_title.position = Vector2(0.0, maxf(8.0, top - TITLE_HEIGHT - 12.0)) + _pushed
	_title.scale = Vector2.ONE * (lerpf(2.4, 1.0, ease(called, 0.4)) + 0.04 * sin(_age * 7.0) * called)
	_title.modulate.a = called
	var counted := clampf((_age - OPEN) / 0.8, 0.0, 1.0)
	_gold_label.visible = counted > 0.0
	_gold_label.text = "+%d gold" % roundi(_gold * counted)
	_gold_label.size = Vector2(size.x, 70.0)
	_gold_label.position = Vector2(0.0, _foot().y + 40.0) + _pushed
	_gold_label.pivot_offset = _gold_label.size / 2.0
	_gold_label.scale = Vector2.ONE * (1.0 + 0.25 * _fading(_age - OPEN - 0.8, 0.25) * float(_gold > 0))


## Icons fly by, until it stops at the right one with a knock.
func _turn_wheel(row: Control, since: float, number: int) -> void:
	var has_stopped := since >= LOCK
	var icon: TextureRect = row.get_meta(&"icon")
	icon.texture = row.get_meta(&"picture") if has_stopped else _wheel[(int(maxf(0.0, since) / WHEEL_STEP) * 5 + number * 7) % _wheel.size()]
	icon.pivot_offset = icon.size / 2.0
	icon.scale = Vector2.ONE * (1.0 + 0.45 * _fading(since - LOCK, PUNCH_SECONDS))
	(row.get_meta(&"lines") as Control).visible = has_stopped
	(row.get_meta(&"shine") as ColorRect).color.a = _fading(since - LOCK, 0.22) * (0.85 if Settings.flashes else 0.2)


## 1 at the moment itself, and then down to 0. Before it 0.
static func _fading(since: float, seconds: float) -> float:
	return clampf(1.0 - since / seconds, 0.0, 1.0) if since >= 0.0 else 0.0


## How far everything is off its place by the knocks.
func _push() -> Vector2:
	if not Settings.shake:
		return Vector2.ZERO
	var strength := 14.0 * _fading(_age - LAND, 0.2) + 30.0 * _fading(_age - OPEN, 0.45)
	for number: int in _rows.size():
		strength += 7.0 * _fading(_age - FIRST_ITEM - number * NEXT_ITEM - LOCK, 0.14)
	if _title.text != "":
		strength += 12.0 * _fading(_age - complete_at(_rows.size()) - 0.3, 0.25)
	return (Vector2(sin(_age * 83.0), cos(_age * 97.0)) * strength).round()


## The middle of the chest's underside.
func _foot() -> Vector2:
	return Vector2(size.x / 2.0, size.y - FOOT)


func _draw_stage() -> void:
	var foot := _foot()
	if _age < OPEN:
		_draw_sucked(foot - Vector2(0.0, 9.0 * PIXEL))
		var fall := 1.0 - minf(_age / LAND, 1.0)
		foot.y -= fall * fall * foot.y + fall * 60.0
		_draw_closed(foot)
		_draw_sparks(_foot(), _age - LAND, 14, 420.0, Color("8a8296"), 0.35, true)
		for number: int in SHAKES.size():
			if _climbs(number):
				var middle := _foot() - Vector2(0.0, 9.0 * PIXEL)
				_draw_ring(middle, _age - SHAKES[number], 0.4, 420.0, LIGHTS[STEPS[number]])
				_draw_sparks(middle, _age - SHAKES[number], 24, 900.0, LIGHTS[STEPS[number]], 0.5)
		return
	var since := _age - OPEN
	var up := ease(clampf(since / 0.18, 0.0, 1.0), 0.4)
	var mouth := foot - Vector2(0.0, (_body.get_height() - 3.0) * PIXEL)
	if _best > 1:
		_draw_rays(mouth, 1500.0 * up, Color(_light, 0.1 if _best < 5 else 0.17))
	var lid := Vector2(_lid.get_width(), _lid.get_height() * lerpf(1.0, 0.75, up)) * PIXEL
	_stage.draw_texture_rect(_lid, Rect2(mouth - Vector2(lid.x / 2.0, lid.y + (LID_UP * up - 2.0) * PIXEL), lid), false)
	_draw_beam(mouth, up, 0.34 + 0.4 * maxf(0.0, 1.0 - since / 0.5))
	var jump := _fading(since, 0.3)
	_stage.draw_set_transform(foot, 0.0, Vector2(1.0 - 0.18 * jump * cos(since * 22.0), 1.0 + 0.3 * jump * cos(since * 22.0)))
	_draw_part(_body, Vector2.ZERO)
	_stage.draw_set_transform(Vector2.ZERO)
	_draw_ring(mouth, since, 0.5, 900.0, _light)
	_draw_ring(mouth, since - 0.1, 0.55, 700.0, Color.WHITE)
	_draw_sparks(mouth, since, 30 + 14 * _best, 1500.0, _light, 0.9)
	_draw_coins(mouth, since)
	for number: int in _rows.size():
		var row := _rows[number]
		var locked := _age - FIRST_ITEM - number * NEXT_ITEM - LOCK
		for side: float in [-1.0, 1.0]:
			_draw_sparks(row.position + ROW / 2.0 + Vector2(ROW.x * 0.46 * side * row.scale.x, 0.0) - _pushed, locked, 12, 620.0, _light, 0.45)
	if _title.text != "":
		var called := _age - complete_at(_rows.size()) - 0.3
		for number: int in _best:  # fireworks
			var at := Vector2(size.x * (0.15 + 0.7 * fmod(number * 0.618 + 0.1, 1.0)), size.y * (0.1 + 0.5 * fmod(number * 0.381, 1.0)))
			_draw_sparks(at, called - number * 0.2, 26, 620.0, _light if number % 2 == 0 else Color.WHITE, 0.8)
	var flash := 1.0 - since / 0.25
	if flash > 0.0 and Settings.flashes:
		_stage.draw_rect(Rect2(Vector2.ZERO, size).grow(50.0), Color(_light, 0.7 * flash))


## Shaking on its foot, each time harder, with light out of the seam.
func _draw_closed(foot: Vector2) -> void:
	var turn := 0.0
	var leak := 0.0
	for number: int in SHAKES.size():
		var since := _age - SHAKES[number]
		if since < 0.0:
			continue
		leak = (number + 1.0) / SHAKES.size()
		if since < SHAKE_SECONDS:
			turn = sin(since * TAU * 11.0) * 0.07 * (number + 1.0) * (1.0 - since / SHAKE_SECONDS)
			foot.y -= sin(since / SHAKE_SECONDS * PI) * 22.0 * (number + 1.0)
	var landed := _fading(_age - LAND, 0.22)
	var shape := Vector2(1.0 + 0.28 * landed, 1.0 - 0.3 * landed)
	var charge := clampf((_age - CHARGE) / (HUSH - CHARGE), 0.0, 1.0)
	if _age >= HUSH:  # it holds its breath, small and still
		shape = Vector2(1.12, 0.8)
	elif charge > 0.0:
		shape = Vector2.ONE * (1.0 + 0.16 * charge)
		turn = sin(_age * TAU * 17.0) * 0.05 * charge
	var light := _light_now()
	_stage.draw_set_transform(foot, turn, shape)
	if leak > 0.0:
		var seam := Vector2(0.0, -8.0 * PIXEL)
		var half := _chest.get_width() * PIXEL / 2.0 - 6.0
		for side: float in [-1.0, 1.0]:
			for ray: int in 3:
				var far := 170.0 * leak * (1.0 + 0.9 * charge)
				var way := Vector2.from_angle(-0.55 + ray * 0.45) * Vector2(side, 1.0)
				var from := seam + Vector2(half * side, 0.0)
				_stage.draw_colored_polygon([from, from + way * far + way.orthogonal() * 16.0,
					from + way * far - way.orthogonal() * 16.0], Color(light, 0.25 + 0.4 * leak))
	_draw_part(_chest, Vector2.ZERO)
	if leak > 0.0:
		_stage.draw_rect(Rect2(-8.5 * PIXEL, -7.0 * PIXEL, 6.0 * PIXEL, PIXEL), Color(light, leak))
		_stage.draw_rect(Rect2(2.5 * PIXEL, -7.0 * PIXEL, 6.0 * PIXEL, PIXEL), Color(light, leak))
	_stage.draw_set_transform(Vector2.ZERO)


func _draw_part(picture: Texture2D, foot: Vector2) -> void:
	var drawn := picture.get_size() * PIXEL
	_stage.draw_texture_rect(picture, Rect2(foot - Vector2(drawn.x / 2.0, drawn.y), drawn), false)


func _draw_beam(mouth: Vector2, up: float, strength: float) -> void:
	var top := lerpf(mouth.y, 0.0, up)
	for layer: int in 3:  # brighter towards the middle
		var low := 95.0 - layer * 26.0
		var high := low + 170.0 - layer * 40.0
		_stage.draw_colored_polygon([mouth + Vector2(-low, 0.0), mouth + Vector2(low, 0.0),
			Vector2(mouth.x + high, top), Vector2(mouth.x - high, top)], Color(_light, strength * 0.45))


func _draw_coins(mouth: Vector2, since: float) -> void:
	var drawn := _coin.get_size() * COIN_PIXEL
	var most: int = COINS[_best]
	for number: int in most:
		var time := since - number * 0.9 / most
		if time < 0.0:
			continue
		# Spread by a fixed pattern instead of luck, so every frame agrees on it.
		var speed := Vector2((fmod(number * 0.618, 1.0) - 0.5) * 900.0, -900.0 - fmod(number * 0.7549, 1.0) * 800.0)
		var floor_at := size.y - 150.0 + fmod(number * 0.4142, 1.0) * 130.0
		var at := mouth.x + speed.x * time
		var high := mouth.y
		var up := -speed.y
		for bounce: int in 3:
			var lands := (up + sqrt(up * up + 2.0 * COIN_GRAVITY * (floor_at - high))) / COIN_GRAVITY
			if time < lands or bounce == 2:
				time = minf(time, lands)
				break
			time -= lands
			up = (COIN_GRAVITY * lands - up) * 0.42
			high = floor_at
		var y := high - up * time + COIN_GRAVITY * time * time / 2.0
		var turned := Vector2(drawn.x * maxf(0.25, absf(cos((since - number * 0.02) * 9.0 + number))), drawn.y)
		_stage.draw_texture_rect(_coin, Rect2(Vector2(at, y) - turned / 2.0, turned), false)


## Little squares that fly apart and shrink. is_low: only along the ground.
func _draw_sparks(from: Vector2, since: float, many: int, speed: float, light: Color, seconds: float, is_low: bool = false) -> void:
	if since < 0.0 or since > seconds:
		return
	var part := since / seconds
	for number: int in many:
		var way := Vector2.from_angle(TAU * fmod(number * 0.618, 1.0)) * (0.35 + 0.65 * fmod(number * 0.7549, 1.0))
		if is_low:
			way.y = -absf(way.y) * 0.25
		var at := from + way * speed * seconds * 0.6 * ease(part, 0.35) + Vector2(0.0, 260.0 * part * part * seconds)
		var wide := (6.0 + 3.0 * (number % 4)) * (1.0 - part)
		_stage.draw_rect(Rect2((at / 3.0).round() * 3.0 - Vector2.ONE * wide / 2.0, Vector2.ONE * wide), Color(light.lerp(Color.WHITE, 0.5 * float(number % 3 == 0)), 1.0 - part * 0.5))


## A ring of squares that runs outwards.
func _draw_ring(middle: Vector2, since: float, seconds: float, far: float, light: Color) -> void:
	if since < 0.0 or since > seconds:
		return
	var part := since / seconds
	var wide := lerpf(26.0, 6.0, part)
	for number: int in 56:
		var at := middle + Vector2.from_angle(TAU * number / 56.0) * far * ease(part, 0.4)
		_stage.draw_rect(Rect2(at - Vector2.ONE * wide / 2.0, Vector2.ONE * wide), Color(light, 0.8 * (1.0 - part)))


## The chest draws in light from all around, faster and faster.
func _draw_sucked(middle: Vector2) -> void:
	var charge := (_age - CHARGE) / (HUSH - CHARGE)
	if charge < 0.0 or charge > 1.0:
		return
	var light := _light_now()
	for number: int in 46:
		var part := charge * 1.5 - 0.5 * fmod(number * 0.7549, 1.0)
		if part <= 0.0 or part >= 1.0:
			continue
		var way := Vector2.from_angle(TAU * fmod(number * 0.618, 1.0) + part * 0.9)
		var far := lerpf(640.0, 40.0, part * part)
		_stage.draw_line(middle + way * far, middle + way * (far + 60.0 * part + 10.0), Color(light, part), 9.0)


func _make_row(card: Build.Card) -> Panel:
	var row := Panel.new()
	row.size = ROW
	row.pivot_offset = ROW / 2.0
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_stylebox_override("panel", LevelCard.make_box(Color(0.1, 0.15, 0.2, 0.96), LevelCard.GOLD if card.is_last else _light))
	var icon := LevelCard.make_icon(card.id, 96.0)
	icon.position = Vector2(16.0, 38.0)
	icon.size = Vector2.ONE * 96.0
	row.add_child(icon)
	var lines := VBoxContainer.new()
	lines.position = Vector2(128.0, 0.0)
	lines.size = Vector2(ROW.x - 144.0, ROW.y)
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override("separation", 0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lines)
	lines.add_child(LevelCard.make_line(card.name, 34, Color.WHITE))
	var level_text := "Level %d%s" % [card.level, " · complete!" if card.is_last else ""]
	lines.add_child(LevelCard.make_line("Evolved!" if card.is_evolution else level_text, 26, LevelCard.GOLD))
	lines.add_child(LevelCard.make_line(card.text, 26, Color("c8d3e0")))
	var shine := ColorRect.new()
	shine.color = Color(1.0, 1.0, 1.0, 0.0)
	shine.size = ROW
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(shine)
	row.set_meta(&"icon", icon)
	row.set_meta(&"picture", icon.texture)
	row.set_meta(&"lines", lines)
	row.set_meta(&"shine", shine)
	return row
