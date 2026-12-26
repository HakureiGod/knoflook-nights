class_name MarshView
extends Node3D
## What the enemies of the marsh do to the ground: the poison of a mushroom, first the part of it that swells up, and
## the spot where a frog will land.

const ART := "res://assets/art/marsh/"
const MOST_LANDINGS := 24
const CLOUDS := 7  # puffs over each patch of poison
const SHINES := 0.55
const POISON := 0.4  # how clear it is on the ground
const LANDING := 0.55
const NEAR := 1.2  # metres from the hero; frogs that land further away are no danger

var _floor: FloorBatch
var _puffs: SpriteBatch


func _init() -> void:
	_floor = FloorBatch.new(SpriteSheet.new({&"poison": load(ART + "spores_floor.png"), &"landing": load(ART + "landing.png")}),
		Spores.MOST + MOST_LANDINGS, 1)
	add_child(_floor)
	var pictures: Dictionary = {}
	for number: int in 3:
		pictures[StringName("swell_%d" % number)] = load(ART + "swell_%d.png" % number)
		pictures[StringName("spores_%d" % number)] = load(ART + "spores_%d.png" % number)
	_puffs = SpriteBatch.new(SpriteSheet.new(pictures), Spores.MOST * CLOUDS)
	_puffs.never_hide()
	add_child(_puffs)


func show_marsh(horde: Horde, kinds: Array[EnemyKind], hero: Vector2) -> void:
	_floor.clear()
	_puffs.multimesh.visible_instance_count = 0
	for cloud: Spores.Cloud in horde.spores.all:
		if cloud.age < 0.0:
			_swell(cloud)
		else:
			_poison(cloud)
	for i: int in horde.count:
		if horde.mood[i] != Flight.READY and horde.mood[i] != Flight.DIVE:
			continue
		var landing := Vector2(horde.aim_x[i], horde.aim_z[i])
		if kinds[horde.kind[i]].moves == &"leap" and landing.distance_to(hero) < NEAR + kinds[horde.kind[i]].radius:
			var there := smoothstep(Leaps.DUCKS, Leaps.DUCKS * 0.5, horde.timer[i]) if horde.mood[i] == Flight.READY else 1.0
			_floor.lay(&"landing", landing, 0.04, 1.0, LANDING * there)


## In three steps, and it shakes more and more.
func _swell(cloud: Spores.Cloud) -> void:
	var part := 1.0 + cloud.age / Spores.SWELLS
	var shake := sin(cloud.age * 60.0) * 0.06 * part
	_puffs.add(StringName("swell_%d" % mini(2, int(part * 3.0))), Vector3(cloud.place.x + shake, 0.0, cloud.place.y))


func _poison(cloud: Spores.Cloud) -> void:
	var there := smoothstep(0.0, 0.15, cloud.age) * (1.0 - smoothstep(Spores.SECONDS, Spores.SECONDS + Spores.GOES, cloud.age))
	_floor.lay(&"poison", cloud.place, 0.03, SHINES, POISON * there)
	for number: int in CLOUDS:
		# Each rises, gets smaller and begins again somewhere else.
		var life := cloud.age * 0.7 + number / float(CLOUDS)
		var part := fmod(life, 1.0)
		if (cloud.age > Spores.SECONDS and part < 0.5) or life < 0.35:
			continue
		var way := Vector2.from_angle((number * 2.4 + floorf(life) * 1.7)) * Spores.RADIUS * (0.25 + 0.55 * fmod(number * 0.618, 1.0))
		var size := 1 if part < 0.15 else 2 if part < 0.5 else 1 if part < 0.75 else 0
		_puffs.add(StringName("spores_%d" % size), Vector3(cloud.place.x + way.x, 0.1 + part * 0.7, cloud.place.y + way.y))
