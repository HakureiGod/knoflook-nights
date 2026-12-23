class_name ChestShow
extends ColorRect
## Opening a chest, while the game stands still: it lands, shakes three times with more and more light
## leaking out, bursts open, and the upgrades rise out of it one by one. The light's colour tells how
## many there are. A tap skips to the end, another one closes it; it also closes by itself.
##
## Everything on screen follows from _age, the seconds since the start, so skipping is just a jump in time.

signal finished

const ART := "res://assets/art/chests/"
const LAND := 0.28  # all these moments in seconds
const SHAKES: Array[float] = [0.5, 0.9, 1.3]
const SHAKE_SECONDS := 0.3
const OPEN := 1.75
const FIRST_ITEM := 1.95
const NEXT_ITEM := 0.42
const RISE_SECONDS := 0.35
const STAY := 1.7  # after the last item
const STAY_PER_ITEM := 0.15
const CLOSE_SECONDS := 0.15
const GUARD_SECONDS := 0.35  # you are still steering: a tap only counts after this

const DIM := 0.82
const PIXEL := 12.0  # the chest's own pixels on the screen
const FOOT := 250.0  # the chest stands this far above the bottom
const LID_UP := 9.0  # chest pixels
const COINS := 9  # for every upgrade
const COIN_PIXEL := 6.0
const COIN_GRAVITY := 2300.0
const ROW := Vector2(620.0, 128.0)
const ROW_GAP := 14.0
const LIGHTS: Dictionary = {1: Color("f4f6ff"), 3: Color("5cb4ff"), 5: Color("ffd541")}
const NOTES: Array[int] = [0, 4, 7, 12, 16]  # half steps: each item sounds higher

var _sounds: Sounds
var _age: float = 0.0
var _items: int = 0
var _gold: int = 0
var _light := Color.WHITE
var _cues: Array[Dictionary] = []  # at, sound, pitch, buzz
var _rows: Array[Control] = []
var _stage := Control.new()
var _gold_label := Label.new()
var _chest: Texture2D = load(ART + "chest.png")
var _lid: Texture2D = load(ART + "chest_lid.png")
var _body: Texture2D = load(ART + "chest_open.png")
var _coin: Texture2D = load(ART + "coin.png")


func _init(sounds: Sounds) -> void:
	_sounds = sounds
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage.draw.connect(_draw_stage)
	add_child(_stage)
	_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gold_label.add_theme_font_size_override("font_size", 52)
	_gold_label.add_theme_color_override("font_color", LevelCard.GOLD)
	_gold_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_gold_label)


## upgrades: what the hero got. items: how many it promised, which also sets the light's colour.
func begin(items: int, upgrades: Array[Build.Card], gold: int) -> void:
	_items = items
	_gold = gold
	_light = LIGHTS[items]
	_age = 0.0
	for old: Control in _rows:
		old.queue_free()
	_rows.clear()
	for card: Build.Card in upgrades:
		var row := _make_row(card)
		add_child(row)
		_rows.append(row)
	_plan_cues()
	show()
	_show_moment()


func stop() -> void:
	hide()


## When the last upgrade has risen.
static func complete_at(upgrades: int) -> float:
	return FIRST_ITEM + maxi(0, upgrades - 1) * NEXT_ITEM + RISE_SECONDS


static func ends_at(upgrades: int) -> float:
	return complete_at(upgrades) + STAY + STAY_PER_ITEM * upgrades


func _plan_cues() -> void:
	_cues = [{"at": LAND, "sound": &"thud", "pitch": 1.0, "buzz": 30}]
	for number: int in SHAKES.size():
		_cues.append({"at": SHAKES[number], "sound": &"rattle", "pitch": 1.0 + 0.15 * number, "buzz": 15 + 10 * number})
	_cues.append({"at": OPEN, "sound": &"chest", "pitch": 1.0, "buzz": 60})
	for number: int in _rows.size():
		_cues.append({"at": FIRST_ITEM + number * NEXT_ITEM, "sound": &"item",
			"pitch": pow(2.0, NOTES[number] / 12.0), "buzz": 15})


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta / Engine.time_scale
	while not _cues.is_empty() and _cues[0].at <= _age:
		var cue: Dictionary = _cues.pop_front()
		_sounds.play(cue.sound, cue.pitch)
		_sounds.buzz(cue.buzz)
	if _age >= ends_at(_rows.size()) + CLOSE_SECONDS:
		hide()
		finished.emit()
		return
	_show_moment()


func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if not visible or touch == null or not touch.pressed:
		return
	get_viewport().set_input_as_handled()
	if _age < GUARD_SECONDS:
		return
	var complete := complete_at(_rows.size())
	if _age < complete:
		if _age < OPEN:
			_sounds.play(&"chest")
		_sounds.play(&"item", pow(2.0, NOTES[maxi(0, _rows.size() - 1)] / 12.0))
		_cues.clear()
		_age = complete
	else:
		_age = maxf(_age, ends_at(_rows.size()))


func _show_moment() -> void:
	modulate.a = 1.0 - clampf((_age - ends_at(_rows.size())) / CLOSE_SECONDS, 0.0, 1.0)
	color = Color(0.04, 0.07, 0.09, DIM * clampf(_age / 0.15, 0.0, 1.0))
	var mouth := _foot() - Vector2(0.0, _body.get_height() * PIXEL)
	var top := mouth.y - LID_UP * PIXEL - 60.0 - _rows.size() * (ROW.y + ROW_GAP)
	for number: int in _rows.size():
		var row := _rows[number]
		var part := clampf((_age - FIRST_ITEM - number * NEXT_ITEM) / RISE_SECONDS, 0.0, 1.0)
		var place := Vector2((size.x - ROW.x) / 2.0, top + number * (ROW.y + ROW_GAP))
		row.visible = part > 0.0
		row.scale = Vector2.ONE * lerpf(0.15, 1.0, ease(part, 0.35))
		row.position = (mouth - ROW / 2.0).lerp(place, ease(part, 0.35)) + Vector2(0.0, -40.0 * sin(part * PI))
	var counted := clampf((_age - OPEN) / 0.8, 0.0, 1.0)
	_gold_label.visible = counted > 0.0
	_gold_label.text = "+%d gold" % roundi(_gold * counted)
	_gold_label.size = Vector2(size.x, 70.0)
	_gold_label.position = Vector2(0.0, _foot().y + 40.0)
	_stage.queue_redraw()


## The middle of the chest's underside.
func _foot() -> Vector2:
	return Vector2(size.x / 2.0, size.y - FOOT)


func _draw_stage() -> void:
	var foot := _foot()
	if _age < OPEN:
		var fall := 1.0 - minf(_age / LAND, 1.0)
		foot.y -= fall * fall * foot.y + fall * 60.0
		_draw_closed(foot)
		return
	var since := _age - OPEN
	var up := ease(clampf(since / 0.18, 0.0, 1.0), 0.4)
	var mouth := foot - Vector2(0.0, (_body.get_height() - 3.0) * PIXEL)
	if _items > 1:
		_draw_rays(mouth, up)
	var lid := Vector2(_lid.get_width(), _lid.get_height() * lerpf(1.0, 0.75, up)) * PIXEL
	_stage.draw_texture_rect(_lid, Rect2(mouth - Vector2(lid.x / 2.0, lid.y + (LID_UP * up - 2.0) * PIXEL), lid), false)
	_draw_beam(mouth, up, 0.34 + 0.4 * maxf(0.0, 1.0 - since / 0.5))
	_draw_part(_body, foot)
	_draw_coins(mouth, since)
	var flash := 1.0 - since / 0.25
	if flash > 0.0:
		_stage.draw_rect(Rect2(Vector2.ZERO, size), Color(_light, 0.45 * flash))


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
			turn = sin(since * TAU * 11.0) * 0.06 * (number + 1.0) * (1.0 - since / SHAKE_SECONDS)
	_stage.draw_set_transform(foot, turn)
	if leak > 0.0:
		var seam := Vector2(0.0, -8.0 * PIXEL)
		var half := _chest.get_width() * PIXEL / 2.0 - 6.0
		for side: float in [-1.0, 1.0]:
			for ray: int in 3:
				var way := Vector2.from_angle(-0.55 + ray * 0.45) * Vector2(side, 1.0)
				var from := seam + Vector2(half * side, 0.0)
				_stage.draw_colored_polygon([from, from + way * 170.0 * leak + way.orthogonal() * 16.0,
					from + way * 170.0 * leak - way.orthogonal() * 16.0], Color(_light, 0.25 + 0.4 * leak))
	_draw_part(_chest, Vector2.ZERO)
	if leak > 0.0:
		_stage.draw_rect(Rect2(-8.5 * PIXEL, -7.0 * PIXEL, 6.0 * PIXEL, PIXEL), Color(_light, leak))
		_stage.draw_rect(Rect2(2.5 * PIXEL, -7.0 * PIXEL, 6.0 * PIXEL, PIXEL), Color(_light, leak))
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


## Slowly turning, only for the better chests.
func _draw_rays(middle: Vector2, up: float) -> void:
	for number: int in 10:
		var way := Vector2.from_angle(_age * 0.5 + TAU * number / 10.0)
		_stage.draw_colored_polygon([middle, middle + way.rotated(0.13) * 1500.0 * up, middle + way.rotated(-0.13) * 1500.0 * up],
			Color(_light, 0.1 if _items < 5 else 0.17))


func _draw_coins(mouth: Vector2, since: float) -> void:
	var drawn := _coin.get_size() * COIN_PIXEL
	for number: int in _items * COINS:
		var time := since - number * 0.9 / (_items * COINS)
		if time < 0.0:
			continue
		# Spread by a fixed pattern instead of luck, so every frame agrees on it.
		var speed := Vector2((fmod(number * 0.618, 1.0) - 0.5) * 760.0, -900.0 - fmod(number * 0.377, 1.0) * 600.0)
		var at := mouth + speed * time + Vector2(0.0, COIN_GRAVITY * time * time / 2.0)
		if at.y > size.y + drawn.y:
			continue
		var turned := Vector2(drawn.x * maxf(0.25, absf(cos(time * 9.0 + number))), drawn.y)
		_stage.draw_texture_rect(_coin, Rect2(at - turned / 2.0, turned), false)


func _make_row(card: Build.Card) -> Panel:
	var row := Panel.new()
	row.size = ROW
	row.pivot_offset = ROW / 2.0
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_stylebox_override("panel", LevelCard.make_box(Color(0.1, 0.15, 0.2, 0.96), LevelCard.GOLD if card.is_last else _light))
	var icon := LevelCard.make_icon(card.id, 80.0)
	icon.position = Vector2(24.0, 24.0)
	icon.size = Vector2.ONE * 80.0
	row.add_child(icon)
	var lines := VBoxContainer.new()
	lines.position = Vector2(128.0, 0.0)
	lines.size = Vector2(ROW.x - 144.0, ROW.y)
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override("separation", 0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lines)
	lines.add_child(LevelCard.make_line(card.name, 34, Color.WHITE))
	lines.add_child(LevelCard.make_line("Level %d%s" % [card.level, " · complete!" if card.is_last else ""], 26, LevelCard.GOLD))
	lines.add_child(LevelCard.make_line(card.text, 26, Color("c8d3e0")))
	return row
