class_name TestScreen
extends ColorRect
## Everything to try things out, on tabs. The night stands still behind it. What each button does is up to TestTools.

signal closed

const GUARD_SECONDS := 0.25
const COLUMNS := 5
const TILE := Vector2(126.0, 124.0)
const ICON := 60.0
const SIDE := 28.0
const TOP := 44.0
const DONE_HEIGHT := 92.0
const DARK := Color("12171c")
const TEXT := Color("c8d3e0")
const GREY := Color("5c6a78")

var _tools: TestTools
var _sounds: Sounds
var _open_since: int = 0
var _tab: StringName = &""
var _lines := VBoxContainer.new()
var _tabs := HBoxContainer.new()
var _grid := GridContainer.new()
var _roll := ScrollContainer.new()  # there can be more than fits
var _ways := HBoxContainer.new()  # what a tap on this tab does
var _said := Label.new()


func _init(tools: TestTools, sounds: Sounds) -> void:
	_tools = tools
	_sounds = sounds
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = DARK
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lines.offset_left = SIDE
	_lines.offset_right = -SIDE
	_lines.offset_top = TOP
	_lines.offset_bottom = -TOP - DONE_HEIGHT - 16.0
	_lines.add_theme_constant_override("separation", 16)
	add_child(_lines)
	_tabs.add_theme_constant_override("separation", 8)
	_lines.add_child(_tabs)
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_roll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_roll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_roll.scroll_deadzone = 16
	_roll.add_child(_grid)
	_lines.add_child(_roll)
	_said.add_theme_font_size_override("font_size", 28)
	_said.add_theme_color_override("font_color", LevelCard.GOLD)
	_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_said.clip_text = true
	_lines.add_child(_said)
	_ways.add_theme_constant_override("separation", 8)
	_ways.custom_minimum_size.y = 72.0
	_lines.add_child(_ways)
	var done := _make_button("Back to the night", 36, true)
	done.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	done.offset_left = SIDE
	done.offset_right = -SIDE
	done.offset_top = -TOP - DONE_HEIGHT
	done.offset_bottom = -TOP
	done.pressed.connect(close)
	add_child(done)
	hide()


## Where you were the last time.
func begin() -> void:
	_open_since = Time.get_ticks_msec()
	show()
	_said.text = ""
	_show_tab(_tab if _tab != &"" else TestTools.TABS[0])


func close() -> void:
	if not visible or _is_too_soon():
		return
	hide()
	closed.emit()


func _is_too_soon() -> bool:
	return Time.get_ticks_msec() - _open_since < GUARD_SECONDS * 1000.0


func _show_tab(tab: StringName) -> void:
	if tab != _tab:
		_roll.scroll_vertical = 0
	_tab = tab
	_clear(_tabs)
	for one: StringName in TestTools.TABS:
		var button := _make_button(one, 22, one == tab)
		button.custom_minimum_size.y = 72.0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			_sounds.play(&"choose")
			_said.text = ""
			_show_tab.call_deferred(one))
		_tabs.add_child(button)
	_clear(_grid)
	for item: TestItem in _tools.items(tab):
		_grid.add_child(_make_tile(item))
	_show_ways()


func _show_ways() -> void:
	_clear(_ways)
	var ways := _tools.ways(_tab)
	for number: int in ways.size():
		var button := _make_button(ways[number], 24, number == _tools.way_of(_tab))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			_sounds.play(&"item")
			_tools.use_way(_tab, number)
			_show_ways.call_deferred())
		_ways.add_child(button)


func _make_tile(item: TestItem) -> Button:
	var tile := _make_button("", 20, item.is_golden)
	tile.custom_minimum_size = TILE
	tile.mouse_filter = Control.MOUSE_FILTER_PASS  # so you can roll with your thumb on it
	tile.set_meta(&"item", item)
	var parts := VBoxContainer.new()
	parts.set_anchors_preset(Control.PRESET_FULL_RECT)
	parts.offset_top = 6.0 if item.picture != null or not item.badge.is_valid() else 28.0  # room for the badge
	parts.offset_bottom = -6.0
	parts.alignment = BoxContainer.ALIGNMENT_CENTER
	parts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parts.add_theme_constant_override("separation", 2)
	tile.add_child(parts)
	if item.picture != null:
		var picture := TextureRect.new()
		picture.texture = item.picture
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2.ONE * ICON
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parts.add_child(picture)
	var word := LevelCard.make_line(item.name, 24, TEXT)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	word.add_theme_constant_override("line_spacing", -4)
	word.autowrap_mode = TextServer.AUTOWRAP_WORD
	word.add_theme_font_size_override("font_size", _size_for(item.name, 19 if item.picture != null else 24))
	parts.add_child(word)
	var badge := Label.new()
	badge.name = "Badge"
	badge.add_theme_font_size_override("font_size", 24)
	badge.add_theme_color_override("font_color", LevelCard.GOLD)
	badge.set_anchors_preset(Control.PRESET_FULL_RECT)
	badge.offset_right = -9.0
	badge.offset_top = 3.0
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(badge)
	_show_badge(tile)
	tile.pressed.connect(_tap.bind(item))
	return tile


func _tap(item: TestItem) -> void:
	if _is_too_soon():
		return
	_sounds.play(&"item")
	if item.closes:
		hide()
		closed.emit()
		item.act.call()
		return
	var said: Variant = item.act.call()
	_said.text = said if said is String else item.name
	for tile: Button in _grid.get_children():
		_show_badge(tile)


## As big as it can be while the longest word still fits.
func _size_for(text: String, most: int) -> int:
	var font := ThemeDB.get_project_theme().default_font if ThemeDB.get_project_theme() != null else ThemeDB.fallback_font
	for font_size: int in range(most, 10, -1):
		var fits := func(word: String) -> bool:
			return font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= TILE.x - 14.0
		if Array(text.split(" ")).all(fits):
			return font_size
	return 10


func _show_badge(tile: Button) -> void:
	var item: TestItem = tile.get_meta(&"item")
	var text: String = item.badge.call() if item.badge.is_valid() else ""
	(tile.get_node("Badge") as Label).text = text
	_paint(tile, item.is_golden or text != "")


func _make_button(text: String, font_size: int, is_golden: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", font_size)
	_paint(button, is_golden)
	return button


static func _paint(button: Button, is_golden: bool) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		var box := LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD) if is_golden else LevelCard.make_box(Color("1b242b"), GREY)
		if state == "pressed":
			box.border_color = Color.WHITE
		box.content_margin_left = 4.0
		box.content_margin_right = 4.0
		button.add_theme_stylebox_override(state, box)


func _clear(box: Container) -> void:
	for old: Node in box.get_children():
		box.remove_child(old)
		old.queue_free()
