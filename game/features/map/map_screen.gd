class_name MapScreen
extends Question
## The whole world, as far as it was explored. The game stands still. A tap anywhere closes it.

signal closed

const ACROSS := 252  # squares: the world and its edge
const WIDEST := 0.98  # of the screen
const TALLEST := 0.66
const ICON := 44.0
const NAMES := {
	&"home": "Your fire", &"treasure": "Treasure", &"chest": "Chest", &"shrine": "Shrine", &"campfire": "Campfire",
	&"dungeon": "Dungeon", &"weapon": "Weapon", &"anvil": "Anvil", &"visitor": "Visitor", &"boss": "Boss", &"hero": "You",
}

var sheet := MapSheet.new(ACROSS)

var _middle: Vector2
var _found: Dictionary[StringName, PackedVector2Array] = {}


func _init() -> void:
	super()
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.offset_left = 0.0
	_list.offset_right = 0.0
	sheet.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func begin(title: String, middle: Vector2, found: Dictionary[StringName, PackedVector2Array]) -> void:
	_middle = middle
	_found = found
	if sheet.get_parent() != null:
		_list.remove_child(sheet)  # it stays; the rest is made anew
	_clear()
	var window := get_tree().root
	var real := maxi(1, floori(minf(window.size.x * WIDEST, window.size.y * TALLEST) / ACROSS))  # whole pixels of the phone
	sheet.pixel = real / window.get_screen_transform().get_scale().x
	_add_line(title, 48, Color.WHITE)
	_list.add_child(sheet)
	_list.add_child(_make_names())
	_add_button("Close", 48, true, closed.emit)
	sheet.show_map(_middle, _found)
	_open()


func close() -> void:
	if visible:
		hide()
		closed.emit()


func _process(_delta: float) -> void:
	if visible:
		sheet.show_map(_middle, _found)  # the hero blinks


func _gui_input(event: InputEvent) -> void:
	var tap := event as InputEventMouseButton
	if tap != null and tap.pressed and Time.get_ticks_msec() - _open_since >= GUARD_SECONDS * 1000.0:
		close()


## What the pictures mean, for as far as they are on the map.
func _make_names() -> HFlowContainer:
	var names := HFlowContainer.new()
	names.alignment = FlowContainer.ALIGNMENT_CENTER
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names.add_theme_constant_override("h_separation", 28)
	names.add_theme_constant_override("v_separation", 10)
	for kind: StringName in _found:
		if _found[kind].is_empty():
			continue
		var pair := HBoxContainer.new()
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := TextureRect.new()
		icon.texture = MapSheet.icon_of(kind)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.custom_minimum_size = Vector2.ONE * ICON
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair.add_child(icon)
		var word := LevelCard.make_line(NAMES[kind], 28, Color.WHITE)
		word.autowrap_mode = TextServer.AUTOWRAP_OFF
		pair.add_child(word)
		names.add_child(pair)
	return names
