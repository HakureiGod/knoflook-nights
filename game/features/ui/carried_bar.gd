class_name CarriedBar
extends HBoxContainer
## What you carry, at the bottom of the screen during a night: weapons on the left, charms on the right, with their levels.
## Empty places show how many you can still take. It never takes a finger away from the steering.

const SLOT := 64.0
const ICON := 46.0
const GAP := 6
const BETWEEN := 14.0  # weapons and charms
const EMPTY := 0.4  # how clear an empty place is
const POP := 1.35
const POP_SECONDS := 0.3
const EDGE := Color("6d6488")

var _shown: Dictionary[StringName, int] = {}  # id to level
var _places := Vector2i.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", GAP)


## Call it whenever something may have changed. Whatever is new or stronger jumps up for a moment.
func show_build(build: Build) -> void:
	var weapons := Carried.weapon_ids(build)
	var charms := build.charm_ids()
	var now: Dictionary[StringName, int] = {}
	for id: StringName in weapons + charms:
		now[id] = build.level_of(id)
	var places := Vector2i(maxi(build.weapon_slots, weapons.size()), maxi(Build.CHARM_SLOTS, charms.size()))
	if now == _shown and now.keys() == _shown.keys() and places == _places:
		return
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	_add_group(weapons, places.x, build)
	var gap := Control.new()
	gap.custom_minimum_size.x = BETWEEN
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gap)
	_add_group(charms, places.y, build)
	_shown = now
	_places = places


func _add_group(ids: Array, places: int, build: Build) -> void:
	for number: int in places:
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2.ONE * SLOT
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(slot)
		if number >= ids.size():
			slot.add_theme_stylebox_override("panel", LevelCard.make_box(Color(0.08, 0.07, 0.12, 0.7), EDGE))
			slot.modulate.a = EMPTY
			continue
		var id: StringName = ids[number]
		var is_special := build.is_special(id)
		slot.add_theme_stylebox_override("panel", LevelCard.make_box(Color(0.08, 0.07, 0.12, 0.78), LevelCard.GOLD if is_special else EDGE))
		var icon := LevelCard.make_icon(id, ICON)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		icon.position = Vector2.ONE * (SLOT - ICON) / 2.0
		icon.size = Vector2.ONE * ICON
		if not is_special:  # those have only one level
			slot.add_child(_make_level(build.level_of(id)))
		if _shown.get(id, 0) != build.level_of(id) and is_inside_tree():
			slot.pivot_offset = Vector2.ONE * SLOT / 2.0
			slot.scale = Vector2.ONE * POP
			slot.create_tween().tween_property(slot, "scale", Vector2.ONE, POP_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _make_level(level: int) -> Label:
	var word := Label.new()
	word.text = str(level)
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	word.set_anchors_preset(Control.PRESET_FULL_RECT)
	word.offset_right = -5.0
	word.offset_bottom = 3.0
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	word.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	word.add_theme_font_size_override("font_size", 28)
	word.add_theme_constant_override("outline_size", 10)
	word.add_theme_color_override("font_color", LevelCard.GOLD)
	word.add_theme_color_override("font_outline_color", Color("18142a"))
	return word
