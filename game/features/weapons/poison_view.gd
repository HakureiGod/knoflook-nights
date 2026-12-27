class_name PoisonView
extends SpriteBatch
## Purple bubbles on everyone who is poisoned, clouds where a bottle breaks or somebody bursts, and the drops that jump
## from one to the next.

const ART := "res://assets/art/effects/"
const MOST := 140
const MOST_BUBBLES := 80
const CLOUD_SECONDS := 0.55
const PUFFS := 7  # in every cloud
const FEW_PUFFS := 4  # when somebody bursts: many do at once, and you must still see the crowd
const DROP_SECONDS := 0.22
const MOST_CLOUDS := 8

var _clouds: Array[Dictionary] = []  # place, radius, age
var _drops: Array[Dictionary] = []  # from, to, age


func _init() -> void:
	var pictures: Dictionary = {&"drop": load(ART + "poison_drop.png")}
	for number: int in 3:
		pictures[StringName("bubble_%d" % number)] = load(ART + "poison_bubble_%d.png" % number)
		pictures[StringName("puff_%d" % number)] = load(ART + "poison_puff_%d.png" % number)
	super(SpriteSheet.new(pictures), MOST)
	let_glow(0.8)
	bring_forward(1.0)
	never_hide()


func watch(horde: Horde) -> void:
	horde.poison_burst.connect(func(place: Vector2, radius: float, is_small: bool) -> void:
		if _clouds.size() == MOST_CLOUDS:
			_clouds.pop_front()
		_clouds.append({"place": place, "radius": radius, "is_small": is_small, "age": 0.0}))
	horde.poison_jumped.connect(func(from: Vector2, to: Vector2) -> void:
		_drops.append({"from": from, "to": to, "age": 0.0}))


func show_poison(horde: Horde, between: float) -> void:
	multimesh.visible_instance_count = 0
	if horde == null:
		return
	var delta := get_process_delta_time()
	for one: Dictionary in _clouds + _drops:
		one.age += delta
	_clouds = _clouds.filter(func(one: Dictionary) -> bool: return one.age < CLOUD_SECONDS)
	_drops = _drops.filter(func(one: Dictionary) -> bool: return one.age < DROP_SECONDS)
	for cloud: Dictionary in _clouds:
		var part: float = cloud.age / CLOUD_SECONDS
		var puffs := FEW_PUFFS if cloud.is_small else PUFFS
		for number: int in puffs:
			var at: Vector2 = cloud.place + Vector2.from_angle(TAU * number / puffs + cloud.place.x) * cloud.radius * ease(part, 0.35) * 0.85
			_put(StringName("puff_%d" % (1 + int(part * 2.0) if cloud.is_small else int(part * 3.0))), at, 0.5 * part)
	for drop: Dictionary in _drops:
		var part: float = drop.age / DROP_SECONDS
		_put(&"drop", drop.from.lerp(drop.to, part), 0.4 + 4.0 * part * (1.0 - part) * 0.7)
	if not horde.has_poisoned():
		return
	var now := Time.get_ticks_msec() / 1000.0
	var bubbles := 0
	for i: int in horde.count:
		if not horde.is_poisoned(i):
			continue
		bubbles += 1
		if bubbles > MOST_BUBBLES:
			return
		var rise := fmod(now * 1.3 + i * 0.37, 1.0)
		_put(StringName("bubble_%d" % int(rise * 3.0)), Vector2(lerpf(horde.old_x[i], horde.x[i], between),
			lerpf(horde.old_z[i], horde.z[i], between)), 0.5 + rise * 0.7)


func _put(picture: StringName, place: Vector2, height: float) -> void:
	if multimesh.visible_instance_count < MOST:
		add(picture, Vector3(place.x, height, place.y))
