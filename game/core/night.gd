class_name Night
extends RefCounted
## How one night went.

var seconds: float = 0.0
var level: int = 1
var killed: int = 0
var gold: int = 0
var is_hard: bool = false


static func from(saved: Dictionary) -> Night:
	var night := Night.new()
	night.seconds = float(saved.get("seconds", 0.0))
	night.level = int(saved.get("level", 1))
	night.killed = int(saved.get("killed", 0))
	night.gold = int(saved.get("gold", 0))
	night.is_hard = bool(saved.get("is_hard", false))
	return night


func to_dictionary() -> Dictionary:
	return {"seconds": seconds, "level": level, "killed": killed, "gold": gold, "is_hard": is_hard}


## Whole seconds count, because that's what you see. The same time: whoever beat more enemies.
func beats(other: Night) -> bool:
	if other == null:
		return true
	var mine := whole_seconds(seconds)
	var theirs := whole_seconds(other.seconds)
	return mine > theirs or (mine == theirs and killed > other.killed)


static func whole_seconds(time: float) -> int:
	return int(time + 0.001)  # adding up ticks ends a hair below the whole second


static func clock(time: float) -> String:
	var whole := whole_seconds(time)
	return "%d:%02d" % [whole / 60, whole % 60]
