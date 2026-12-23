class_name EvolveHint
extends HBoxContainer
## Glowing pictures of the weapons that are ready to evolve, next to a chest: that is what they need.

const ICON := 48.0
const PULSES_PER_SECOND := 1.2
const CHEST := "res://assets/art/chests/chest.png"

var _shown: Array[StringName] = []
var _seconds: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 10)
	hide()


## Returns whether one is new, so you can hear it.
func show_ready(weapons: Array[StringName]) -> bool:
	if weapons == _shown:
		return false
	var has_new := weapons.any(func(id: StringName) -> bool: return id not in _shown)
	_shown = weapons.duplicate()
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	for id: StringName in weapons:
		add_child(LevelCard.make_icon(id, ICON))
	var words := Label.new()
	words.text = "ready! Find a"
	words.add_theme_font_size_override("font_size", 32)
	words.add_theme_color_override("font_color", LevelCard.GOLD)
	add_child(words)
	var chest := LevelCard.make_icon(weapons[0] if not weapons.is_empty() else &"garlic_cloud", ICON)
	chest.texture = load(CHEST)
	add_child(chest)
	visible = not weapons.is_empty()
	return has_new


func _process(delta: float) -> void:
	_seconds += delta
	var light := 1.0 + 0.45 * (0.5 + 0.5 * sin(_seconds * TAU * PULSES_PER_SECOND))
	modulate = Color(light, light, light * 0.9)
