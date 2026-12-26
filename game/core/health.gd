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

var _safe: float = 0.0


func _init(health: int = START) -> void:
	most = health
	left = health


func tick() -> void:
	_safe = maxf(0.0, _safe - Horde.TICK)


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
