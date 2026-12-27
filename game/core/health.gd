class_name Health
extends RefCounted
## The hero's health. It's low, so every hit counts: four or five and it's over. After one, nothing can hurt for a
## moment, so one mistake never costs more than one hit.

const START := 140  # lasting upgrades will add to this
const SAFE_SECONDS := 1.2  # after a hit
const LEVEL_SAFE_SECONDS := 1.0  # after choosing a card
const LEVEL_HEAL := 7  # five levels make up for one hit

var most: int
var left: int

var mending: float = 0.0  ## health that comes back by itself, a second

var _safe: float = 0.0
var _mended: float = 0.0  # not yet a whole one


func _init(health: int = START) -> void:
	most = health
	left = health


func tick() -> void:
	_safe = maxf(0.0, _safe - Horde.TICK)
	if left == most or left <= 0:
		_mended = 0.0
		return
	_mended += mending * Horde.TICK
	if _mended >= 1.0:
		_mended -= 1.0
		heal(1)


func is_safe() -> bool:
	return _safe > 0.0 or left <= 0


func part() -> float:
	return float(left) / most


## Returns whether it hurt.
func hurt(damage: int) -> bool:
	if damage <= 0 or is_safe():
		return false
	left = maxi(0, left - damage)
	_safe = SAFE_SECONDS
	return true


func heal(more: int) -> void:
	if left > 0:
		left = mini(most, left + more)


## More: the extra comes filled. Less: only what no longer fits is lost.
func change_most(more: int) -> void:
	most = maxi(1, most + more)
	left = mini(most, left + maxi(0, more)) if left > 0 else 0


## Gives back this part of what was lost.
func recover(share: float) -> void:
	heal(ceili((most - left) * share))


func keep_safe(seconds: float) -> void:
	_safe = maxf(_safe, seconds)
