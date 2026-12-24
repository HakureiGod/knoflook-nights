class_name Hints
extends RefCounted
## Three short hints for someone who plays for the first time. Each stays until you have done what it says,
## and never comes back.

const MOVE := &"move"
const CLOVES := &"cloves"
const CHEST := &"chest"
const TEXTS := {
	MOVE: "Drag your thumb to walk",
	CLOVES: "Pick up cloves to get stronger",
	CHEST: "Walk to the chest to open it",
}
const WALKED := 2.0  # metres
const LEAST := 3.0  # seconds; time to read it, also when you did it at once
const WAIT := 0.8  # seconds between two hints

var showing: StringName = &""

var _known: Array[StringName] = []
var _done: Dictionary = {}
var _age: float = 0.0
var _wait: float = WAIT
var _walked: float = 0.0


func _init(known: Array[StringName] = []) -> void:
	_known = known.duplicate()


func is_over() -> bool:
	return _known.size() >= TEXTS.size()


## Call it once a frame while the night goes on. walked: metres since the last time. Returns the hint that
## was just learned, or nothing.
func tick(seconds: float, walked: float, has_cloves: bool, has_chest: bool) -> StringName:
	_walked += walked
	if _walked >= WALKED:
		_done[MOVE] = true
	if showing != &"":
		_age += seconds
		if not _done.has(showing) or _age < LEAST:
			return &""
		var learned := showing
		_known.append(learned)
		showing = &""
		_wait = WAIT
		return learned
	_wait -= seconds
	if _wait > 0.0:
		return &""
	if MOVE not in _known:
		_show(MOVE)
	elif CLOVES not in _known and (has_cloves or _done.has(CLOVES)):
		_show(CLOVES)
	elif CHEST not in _known and has_chest:
		_show(CHEST)
	return &""


func has_gathered() -> void:
	_done[CLOVES] = true


## Whoever has opened one needs no hint any more. Returns whether that is news.
func has_opened() -> bool:
	_done[CHEST] = true
	if CHEST in _known:
		return false
	_known.append(CHEST)
	if showing == CHEST:
		showing = &""
		_wait = WAIT
	return true


func _show(hint: StringName) -> void:
	showing = hint
	_age = 0.0
