class_name CharmWork
extends RefCounted
## What the charms do from moment to moment: some only help while you walk, or when it almost goes wrong.

const ROSE := &"thorny_rose"
const ROSE_DAMAGE := 40.0  # for each level
const ROSE_TICKS := 15  # from one prick to the next
const WALK_SECONDS := 3.0  # until the stick helps with all it has
const STOP_SECONDS := 0.5  # until that is gone; not at once, or every turn would cost it
const WALKED := 0.02  # metres in a tick
const JUMPED := 1.0  # that was a door, not a step
const CRACKED_BELOW := 0.4  # of the health

var walked: float = 0.0  ## from 0 to 1

var _before := Vector2.INF
var _until_rose: int = 0


## Call it once a tick, before the weapons. health: the part that is left.
func tick(build: Build, horde: Horde, hero: Vector2, health: float) -> void:
	var step := hero.distance_to(_before)
	_before = hero
	if step > WALKED and step < JUMPED:
		walked = minf(1.0, walked + Horde.TICK / WALK_SECONDS)
	else:
		walked = maxf(0.0, walked - Horde.TICK / STOP_SECONDS)
	horde.damage_part = 1.0 + build.extra(&"walked") * walked
	if health < CRACKED_BELOW:
		horde.damage_part *= build.boost(&"cracked")
	horde.boss_part = build.boost(&"bosses")
	horde.lucky = build.extra(&"lucky")
	horde.honey = build.extra(&"honey")
	_until_rose -= 1
	if _until_rose <= 0 and build.level_of(ROSE) > 0:
		if horde.prick(hero, roundi(ROSE_DAMAGE * build.level_of(ROSE) * build.boost(&"damage")), ROSE):
			_until_rose = ROSE_TICKS
