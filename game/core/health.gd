class_name Health
extends RefCounted
## The hero's hearts. There are few, so every hit counts. After one, nothing can hurt for a moment: one
## mistake never costs more than one heart.

const START_HEARTS := 3  # lasting upgrades will add to this
const SAFE_SECONDS := 1.2  # after a hit
const LEVEL_SAFE_SECONDS := 1.0  # after choosing a card
const HEAL_EVERY := 5  # levels

var most: int
var left: int

var _safe: float = 0.0


func _init(hearts: int = START_HEARTS) -> void:
	most = hearts
	left = hearts


func tick() -> void:
	_safe = maxf(0.0, _safe - Horde.TICK)


func is_safe() -> bool:
	return _safe > 0.0 or left <= 0


## Returns whether it hurt.
func hurt(hearts: int) -> bool:
	if hearts <= 0 or is_safe():
		return false
	left = maxi(0, left - hearts)
	_safe = SAFE_SECONDS
	return true


func heal(hearts: int) -> void:
	if left > 0:
		left = mini(most, left + hearts)


## Every few levels give a heart back. from, to: the level before and after.
func heal_for_levels(from: int, to: int) -> void:
	heal(to / HEAL_EVERY - from / HEAL_EVERY)


func keep_safe(seconds: float) -> void:
	_safe = maxf(_safe, seconds)
