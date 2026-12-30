class_name QuakingWeapon
extends SmashingWeapon
## The Earthshaker: a smash that sends off kind.count shock waves, one after another from the same place. The last one
## comes as far as kind.splash. Who stands close feels them all.

const BETWEEN := 0.2  # seconds
const FIRST := 0.5  # the part of the splash that the first one reaches
const NONE := 1000  # waves gone: it has not smashed yet

var _place := Vector2.ZERO
var _waves_gone: int = NONE
var _until_wave: float = 0.0
var _rings: Array[LightRing] = []


func _init() -> void:
	super()
	_rings = [_ring, LightRing.new(FURTHEST * 1.5), LightRing.new(FURTHEST * 1.5)]
	add_child(_rings[1])
	add_child(_rings[2])


func tick(horde: Horde, hero: Vector2) -> void:
	super(horde, hero)
	if _waves_gone >= kind.count:
		return
	_until_wave -= Horde.TICK
	if _until_wave <= 0.0:
		_send_wave(horde, hero)


func _smash(horde: Horde, hero: Vector2) -> void:
	_place = hero
	_waves_gone = 0
	_send_wave(horde, hero)


func _send_wave(horde: Horde, hero: Vector2) -> void:
	var wave := kind.at_level(1)
	wave.damage_rest = kind.damage_rest
	wave.splash = reach_of(_waves_gone)
	horde.daze(_place, wave.splash, kind.stun_seconds)
	horde.hurt_at(_place, wave, hero)
	_rings[_waves_gone % _rings.size()].start(Vector3(_place.x, 0.0, _place.y), wave.splash)
	struck.emit(&"smash")
	_waves_gone += 1
	_until_wave = BETWEEN


## How far a wave comes; 0 is the first.
func reach_of(number: int) -> float:
	return kind.splash * lerpf(FIRST, 1.0, float(number) / maxi(1, kind.count - 1))
