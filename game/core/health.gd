class_name Health
extends RefCounted
## The hero's health. After a hit nothing can hurt for a moment, so there's always time to get away.

const MOST := 100
const SAFE_SECONDS := 0.5  # after a hit
const LEVEL_HEAL := 10  # at every new level
const LEVEL_SAFE_SECONDS := 1.0  # after choosing a card

var left: int = MOST

var _safe: float = 0.0


func tick() -> void:
	_safe = maxf(0.0, _safe - Horde.TICK)


func is_safe() -> bool:
	return _safe > 0.0 or left <= 0


## Returns whether it hurt.
func hurt(damage: int) -> bool:
	if damage <= 0 or is_safe():
		return false
	left = maxi(0, left - damage)
	_safe = SAFE_SECONDS
	return true


func heal(more: int) -> void:
	if left > 0:
		left = mini(MOST, left + more)


func keep_safe(seconds: float) -> void:
	_safe = maxf(_safe, seconds)
