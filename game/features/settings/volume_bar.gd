class_name VolumeBar
extends Control
## Ten blocks: tap one or drag over them.

signal changed(volume: int)

const GAP := 8.0
const OFF := Color("3a3f52")

var volume: int = 0


func _init(start: int) -> void:
	volume = start
	custom_minimum_size = Vector2(380.0, 84.0)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _gui_input(event: InputEvent) -> void:
	var tap := event as InputEventMouseButton
	var move := event as InputEventMouseMotion
	if tap != null and tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT:
		_choose(volume_at(tap.position.x, size.x))
	elif move != null and move.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_choose(volume_at(move.position.x, size.x))


## The left edge is silence.
static func volume_at(x: float, wide: float) -> int:
	return clampi(ceili((x / wide - 0.02) * Settings.MOST), 0, Settings.MOST)


func _choose(wanted: int) -> void:
	if wanted == volume:
		return
	volume = wanted
	queue_redraw()
	changed.emit(volume)


func _draw() -> void:
	var wide := (size.x + GAP) / Settings.MOST - GAP
	for number: int in Settings.MOST:
		var high := lerpf(28.0, size.y - 8.0, float(number) / (Settings.MOST - 1))
		draw_rect(Rect2(roundf(number * (wide + GAP)), size.y - 4.0 - high, roundf(wide), high),
			LevelCard.GOLD if number < volume else OFF)
