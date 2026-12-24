class_name PlantScreen
extends ColorRect
## The garlic plant from close by: a stalk for every path, with an upgrade in every knot. Tap one to read about it, and
## then buy it. What you have is green, and the stalk grows on to the next. All your gold back is one button, free.

signal changed
signal closed

const GUARD_SECONDS := 0.3
const SIDE := 36.0
const PIXEL := 6.0  # the stalks are drawn in squares of this size
const KNOT := 104.0
const ICON := 64.0
const TOP := 268.0  # where the names of the paths are
const DONE := 200.0
const BELOW := 452.0  # for the panel and the buttons
const BULB := Vector2(168.0, 132.0)
const MOST_APART := 210.0
const GROW_SECONDS := 0.45
const SURE_SECONDS := 3.0
const TEST_GOLD := 100
const DARK := Color("0f1a20")
const GREY := Color("95a0bd")
const TEXT := Color("c8d3e0")
const TOO_MUCH := Color("ff7a6a")
const STALK_EDGE := Color("18142a")
const STALK := Color("63ab3f")
const STALK_LIGHT := Color("9acd5a")
const DRY := Color("26363a")
const DRY_LIGHT := Color("31464a")
const GROWN := Color("22472f")

class Knot:
	var upgrade: Plant.Upgrade
	var path: int
	var place: Vector2  ## its middle
	var button: Button
	var tag: Purse
	var is_grown: bool = false

var _sounds: Sounds
var _open_since: int = 0
var _knots: Array[Knot] = []
var _chosen: Knot = null
var _growing: Knot = null  # the stalk is on its way to it
var _grow: float = 1.0
var _sure_until: int = 0
var _seconds: float = 0.0
var _purse := Purse.new(48)
var _stalks := Control.new()
var _panel := HBoxContainer.new()
var _panel_box := PanelContainer.new()
var _back: Button
var _test: Button
var _done: Button
var _names: Array[Label] = []
var _bulb: TextureRect


func _init(sounds: Sounds) -> void:
	_sounds = sounds
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = DARK
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var head := VBoxContainer.new()
	head.set_anchors_preset(Control.PRESET_TOP_WIDE)
	head.offset_top = 56.0
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)
	head.add_child(_centred("Garlic Plant", 60, Color.WHITE))
	_purse.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(_purse)
	_stalks.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stalks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stalks.draw.connect(_draw_stalks)
	add_child(_stalks)
	_bulb = ShopScreen.make_picture("plant/bulb", BULB)
	_bulb.size = BULB
	add_child(_bulb)
	for number: int in Plant.paths.size():
		var word := _centred(Plant.paths[number].name, 38, LevelCard.GOLD)
		add_child(word)
		_names.append(word)
		for upgrade: Plant.Upgrade in Plant.paths[number].upgrades:
			_add_knot(upgrade, number)
	_add_panel()
	_back = _add_button("", _tap_back)
	_back.add_theme_font_size_override("font_size", 28)
	_test = _add_button("+%d" % TEST_GOLD, _tap_test)
	_done = _add_button("Done", close)
	_done.add_theme_stylebox_override("normal", LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD))
	_done.add_theme_stylebox_override("hover", LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD))
	resized.connect(_place_all)
	hide()


func begin() -> void:
	_open_since = Time.get_ticks_msec()
	_chosen = null
	_growing = null
	_sure_until = 0
	show()
	_place_all()
	_refresh()


## Also the phone's back button.
func close() -> void:
	hide()
	closed.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	_seconds += delta
	if _growing != null:
		_grow = minf(1.0, _grow + delta / GROW_SECONDS)
		if _grow >= 1.0:
			_arrive()
	if _sure_until > 0 and Time.get_ticks_msec() > _sure_until:
		_sure_until = 0
		_refresh()
	for knot: Knot in _knots:
		if _growing == null and Plant.can_buy(knot.upgrade):  # breathes a little: you can have this one
			knot.button.scale = Vector2.ONE * (1.0 + 0.035 * sin(_seconds * 5.0))
	_stalks.queue_redraw()


func _tap_knot(knot: Knot) -> void:
	if _is_too_soon() or _growing != null:
		return
	_chosen = knot
	_sounds.play(&"item", 1.2)
	_refresh()


func _tap_buy() -> void:
	if _chosen == null or _growing != null:
		return
	if not Plant.buy(_chosen.upgrade):
		_sounds.play(&"block")
		return
	_sounds.play(&"coin")
	_sounds.buzz(25)
	_growing = _chosen
	_grow = 0.0
	_sure_until = 0
	_refresh()
	changed.emit()


## The stalk has reached the knot.
func _arrive() -> void:
	var knot := _growing
	_growing = null
	knot.is_grown = true
	_sounds.play(&"power")
	_sounds.buzz(45)
	_refresh()
	knot.button.scale = Vector2.ONE * 1.45
	create_tween().tween_property(knot.button, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Asks once more, because then you have to choose everything again.
func _tap_back() -> void:
	if _is_too_soon() or _growing != null or Plant.size() == 0:
		return
	if _sure_until == 0:
		_sure_until = Time.get_ticks_msec() + int(SURE_SECONDS * 1000.0)
		_sounds.play(&"item")
		_refresh()
		return
	_sure_until = 0
	Plant.take_back()
	_sounds.play(&"poof")
	_sounds.play(&"coin")
	_sounds.buzz(30)
	_chosen = null
	_refresh()
	changed.emit()


func _tap_test() -> void:
	Memory.add_gold(TEST_GOLD)
	_sounds.play(&"coin")
	_refresh()


func _is_too_soon() -> bool:
	return Time.get_ticks_msec() - _open_since < GUARD_SECONDS * 1000.0


## Everything as it is now.
func _refresh() -> void:
	_purse.show_gold(Memory.gold)
	for knot: Knot in _knots:
		knot.is_grown = Plant.has(knot.upgrade.id) and knot != _growing
		var is_next := Plant.is_next(knot.upgrade)
		var can_buy := Plant.can_buy(knot.upgrade)
		var fill := GROWN if knot.is_grown else Color("33290f") if can_buy else Color("1b242b")
		var edge := STALK_LIGHT if knot.is_grown else LevelCard.GOLD if can_buy else GREY if is_next else Color("3a464e")
		if knot == _chosen:
			edge = Color.WHITE
		for state: String in ["normal", "hover", "pressed"]:
			knot.button.add_theme_stylebox_override(state, LevelCard.make_box(fill, edge))
		knot.button.get_child(0).modulate.a = 1.0 if knot.is_grown or is_next or knot == _growing else 0.35
		knot.button.scale = Vector2.ONE
		knot.tag.visible = is_next
		knot.tag.tint(LevelCard.GOLD if can_buy else TOO_MUCH)
	_fill_panel()
	_back.disabled = Plant.size() == 0
	_back.text = "Sure? Tap again" if _sure_until > 0 else "Take back all gold"
	_test.visible = Settings.tests


func _fill_panel() -> void:
	for old: Node in _panel.get_children():
		_panel.remove_child(old)
		old.queue_free()
	if _chosen == null:
		var hint := "Your plant is a sprout. Tap an upgrade to help it grow." if Plant.size() == 0 else "Tap an upgrade to read about it."
		var line := _centred(hint, 34, TEXT)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_panel.add_child(line)
		return
	var upgrade := _chosen.upgrade
	var lines := VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation", 2)
	lines.add_child(LevelCard.make_line(upgrade.name, 38, Color.WHITE))
	lines.add_child(LevelCard.make_line(upgrade.text, 29, TEXT))
	_panel.add_child(lines)
	if Plant.has(upgrade.id):
		_panel.add_child(_word("Yours", STALK_LIGHT))
	elif not Plant.is_next(upgrade):
		_panel.add_child(_word("Locked", GREY, 34))
	else:
		_panel.add_child(_buy_button(upgrade))


func _buy_button(upgrade: Plant.Upgrade) -> Button:
	var can_buy := Plant.can_buy(upgrade)
	var buy := Button.new()
	buy.focus_mode = Control.FOCUS_NONE
	buy.custom_minimum_size = Vector2(190.0, 124.0)
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for state: String in ["normal", "hover"]:
		buy.add_theme_stylebox_override(state, LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD) if can_buy
			else LevelCard.make_box(Color("1b242b"), Color("4a4f60")))
	buy.pressed.connect(func() -> void: _tap_buy.call_deferred())  # not while it is still being tapped
	var parts := VBoxContainer.new()
	parts.set_anchors_preset(Control.PRESET_FULL_RECT)
	parts.alignment = BoxContainer.ALIGNMENT_CENTER
	parts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parts.add_theme_constant_override("separation", -2)
	parts.add_child(_centred("Buy" if can_buy else "You need", 40 if can_buy else 28, Color.WHITE if can_buy else GREY))
	var price := Purse.new(38)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	price.show_gold(upgrade.price)
	price.tint(LevelCard.GOLD if can_buy else TOO_MUCH)
	parts.add_child(price)
	buy.add_child(parts)
	return buy


func _add_knot(upgrade: Plant.Upgrade, path: int) -> void:
	var knot := Knot.new()
	knot.upgrade = upgrade
	knot.path = path
	knot.button = Button.new()
	knot.button.focus_mode = Control.FOCUS_NONE
	knot.button.size = Vector2.ONE * KNOT
	knot.button.pivot_offset = Vector2.ONE * KNOT / 2.0
	knot.button.pressed.connect(_tap_knot.bind(knot))
	var icon := ShopScreen.make_picture(upgrade.icon, Vector2.ONE * ICON)
	icon.position = Vector2.ONE * (KNOT - ICON) / 2.0
	icon.size = Vector2.ONE * ICON
	knot.button.add_child(icon)
	add_child(knot.button)
	knot.tag = Purse.new(32)
	knot.tag.alignment = BoxContainer.ALIGNMENT_CENTER
	knot.tag.show_gold(upgrade.price)
	add_child(knot.tag)
	_knots.append(knot)


func _add_panel() -> void:
	var box := LevelCard.make_box(Color("16212a"), Color("4a4f60"))
	box.content_margin_left = 26.0
	box.content_margin_right = 20.0
	_panel_box.add_theme_stylebox_override("panel", box)
	_panel.add_theme_constant_override("separation", 20)
	_panel_box.add_child(_panel)
	add_child(_panel_box)


func _add_button(text: String, answer: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 34)
	button.pressed.connect(answer)
	add_child(button)
	return button


func _place_all() -> void:
	var wide := size.x - SIDE * 2.0
	var bottom := size.y - 48.0
	_done.size = Vector2(DONE, 100.0)
	_done.position = Vector2(size.x - SIDE - DONE, bottom - 100.0)
	_back.size = Vector2(wide - DONE - 20.0, 100.0)
	_back.position = Vector2(SIDE, bottom - 100.0)
	_test.size = Vector2(130.0, 70.0)
	_test.position = Vector2(size.x - SIDE - 130.0, 136.0)
	_panel_box.size = Vector2(wide, 172.0)
	_panel_box.position = Vector2(SIDE, bottom - 100.0 - 22.0 - 172.0)
	var root := _root()
	_bulb.position = root - Vector2(BULB.x / 2.0, BULB.y * 0.3)
	for number: int in _names.size():
		_names[number].size = Vector2(wide / 3.0, 50.0)
		_names[number].position = Vector2(_line_of(number) - wide / 6.0, TOP)
	for knot: Knot in _knots:
		var upgrades := Plant.paths[knot.path].upgrades
		var number := upgrades.find(knot.upgrade)
		var first := root.y - 150.0
		var room := first - (TOP + 50.0 + KNOT / 2.0 + 24.0)
		var apart := minf(MOST_APART, room / maxf(1.0, upgrades.size() - 1.0))
		knot.place = Vector2(_line_of(knot.path) + (18.0 if number % 2 == 1 else -18.0), first - apart * number)
		knot.button.position = knot.place - Vector2.ONE * KNOT / 2.0
		knot.tag.size = Vector2(160.0, 36.0)
		knot.tag.position = knot.place + Vector2(-80.0, KNOT / 2.0 + 4.0)


func _root() -> Vector2:
	return Vector2(size.x / 2.0, size.y - BELOW + 20.0)


func _line_of(path: int) -> float:
	return size.x * (0.5 + 0.315 * (path - (Plant.paths.size() - 1) / 2.0))


## Every path from the bulb through its knots: first dry, and green as far as it has grown.
func _draw_stalks() -> void:
	for number: int in Plant.paths.size():
		var from := _root()
		var way := Vector2.UP
		for knot: Knot in _knots:
			if knot.path != number:
				continue
			var part := 1.0 if knot.is_grown else _grow if knot == _growing else 0.0
			_draw_stalk(from, knot.place, way, part, number)
			from = knot.place
			way = Vector2.UP


func _draw_stalk(from: Vector2, to: Vector2, way: Vector2, green: float, number: int) -> void:
	var bend := maxf(60.0, absf(to.y - from.y) * 0.5)
	var steps := int(from.distance_to(to) / PIXEL * 1.6)
	var squares: Array[Vector2] = []
	for step: int in steps + 1:
		var at := from.bezier_interpolate(from + way * bend, to + Vector2.DOWN * bend, to, float(step) / steps)
		at = (at / PIXEL).floor() * PIXEL
		if squares.is_empty() or squares.back() != at:
			squares.append(at)
	for at: Vector2 in squares:
		_stalks.draw_rect(Rect2(at - Vector2.ONE * PIXEL * 2.0, Vector2.ONE * PIXEL * 5.0), STALK_EDGE)
	var last := int(green * squares.size())
	for place: int in squares.size():
		var is_green := place < last
		var at := squares[place]
		_stalks.draw_rect(Rect2(at - Vector2.ONE * PIXEL, Vector2.ONE * PIXEL * 3.0), STALK if is_green else DRY)
	for place: int in squares.size():
		_stalks.draw_rect(Rect2(squares[place] - Vector2(PIXEL, 0.0), Vector2.ONE * PIXEL), STALK_LIGHT if place < last else DRY_LIGHT)
	for leaf: int in 2:
		var place := int(squares.size() * (0.45 + 0.25 * leaf))
		if place < last:
			_draw_leaf(squares[place], 1.0 if (leaf + number) % 2 == 0 else -1.0)


func _draw_leaf(at: Vector2, side: float) -> void:
	const SHAPE: Array[Vector3i] = [Vector3i(2, 0, 2), Vector3i(3, -1, 3), Vector3i(4, -2, 3), Vector3i(5, -3, 3), Vector3i(6, -3, 2), Vector3i(7, -3, 1)]
	for pass_number: int in 2:
		for column: Vector3i in SHAPE:
			var place := at + Vector2(column.x * side, column.y) * PIXEL
			var tall := column.z * PIXEL
			if pass_number == 0:
				_stalks.draw_rect(Rect2(place - Vector2.ONE * PIXEL, Vector2(PIXEL * 3.0, tall + PIXEL * 2.0)), STALK_EDGE)
			else:
				_stalks.draw_rect(Rect2(place, Vector2(PIXEL, tall)), STALK)
				_stalks.draw_rect(Rect2(place, Vector2.ONE * PIXEL), STALK_LIGHT)


func _centred(text: String, font_size: int, colour: Color) -> Label:
	var line := LevelCard.make_line(text, font_size, colour)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _word(text: String, colour: Color, font_size: int = 40) -> Label:
	var word := _centred(text, font_size, colour)
	word.autowrap_mode = TextServer.AUTOWRAP_OFF
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return word
