class_name Spots
extends RefCounted
## The special spots of the world: shrines and campfires. Every world has its own, far apart, and each works
## once. A shrine gives a power to who stands in its circle long enough. A campfire heals who sits in its
## light, and burns down from the first time it did.

signal healed(spot: Spot, health: int)
signal counted(spot: Spot)  ## a shrine: another second in the circle
signal powered(spot: Spot)  ## a shrine: long enough. The power is running now
signal power_ended

const FILE := "res://data/spots.json"
const SHRINE := &"shrine"
const CAMPFIRE := &"campfire"
const CIRCLE := 2.2  # metres round a shrine
const CHARGE_SECONDS := 5.0
const DRAINS := 0.5  # times as fast as it fills, when you step out
const LIGHT := 3.2  # metres round a fire
const HEALS := 3  # every second
const BURNS := 20.0  # seconds
const EARLY_AT := 30.0  # seconds into the night: a shrine near the hero, so there is something to go to
const EARLY_AWAY := Vector2(17.0, 23.0)
const FELT := 28.0  # metres; from here an arrow shows it

class Spot:
	var kind: StringName
	var place: Vector2
	var charge: float = 0.0  ## a shrine: 0 to 1
	var is_filling: bool = false  ## a shrine: the hero stands in the circle
	var left: float = BURNS  ## a fire: seconds
	var is_used: bool = false
	var _until_heal: float = 0.5

class Power:
	var id: StringName
	var text: String
	var icon: String  ## in assets/art, without .png
	var boosts: StringName
	var part: float
	var seconds: float

var power: Power  ## the one that is running, or null
var power_left: float = 0.0  ## seconds
## Whether it leaves out what prepare() has not found yet, instead of working it out at once.
var is_patient: bool = false
var near: Array[Spot] = []  ## those in the cells round the hero

var _map: WorldMap
var _luck := RandomNumberGenerator.new()
var _apart: float
var _share: float
var _kinds: Dictionary
var _powers: Array[Power] = []
var _cells: Dictionary[Vector2i, Spot] = {}  # null where there is none
var _extra: Array[Spot] = []
var _cell := Vector2i.MAX
var _had_early: bool = false


func _init(map: WorldMap, luck_seed: int = 1) -> void:
	_map = map
	_luck.seed = luck_seed
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	_apart = data.apart
	_share = data.share
	_kinds = data.kinds
	for entry: Dictionary in data.powers:
		var one := Power.new()
		one.id = StringName(entry.id)
		one.text = entry.text
		one.icon = entry.icon
		one.boosts = StringName(entry.boosts)
		one.part = entry.part
		one.seconds = entry.seconds
		_powers.append(one)


## Call it every frame when is_patient. Works for about this many microseconds on the places the hero may come
## near, the nearest first, so finding them never holds up the game.
func prepare(hero: Vector2, budget: int) -> void:
	var from := Time.get_ticks_usec()
	var middle := Vector2i((hero / _apart).floor())
	while Time.get_ticks_usec() - from < budget:
		var cell := _nearest_unknown(middle)
		if cell == Vector2i.MAX:
			return
		var reach := Vector2.ONE * (_apart * 0.4 + 8.0)
		var place := (Vector2(cell) + Vector2(0.5, 0.5)) * _apart
		if _has_spot(cell) and _map.prepare(Rect2(place - reach, reach * 2.0)):
			continue
		_cells[cell] = _make_spot(cell)
		_cell = Vector2i.MAX  # look again


func _nearest_unknown(middle: Vector2i) -> Vector2i:
	var found := Vector2i.MAX
	for row: int in range(-1, 2):
		for column: int in range(-1, 2):
			var cell := middle + Vector2i(column, row)
			if not _cells.has(cell) and (found == Vector2i.MAX
					or cell.distance_squared_to(middle) < found.distance_squared_to(middle)):
				found = cell
	return found


## Call it every horde tick.
func tick(hero: Vector2, is_hurt: bool) -> void:
	_look_round(hero)
	if power != null:
		power_left -= Horde.TICK
		if power_left <= 0.0:
			power = null
			power_ended.emit()
	for spot: Spot in near:
		if spot.is_used:
			continue
		if spot.kind == SHRINE:
			_fill(spot, spot.place.distance_to(hero) < CIRCLE)
		else:
			_burn(spot, is_hurt and spot.place.distance_to(hero) < LIGHT)


## The shrine that is there early in every night. Returns it when it appears, once.
func look_for_early(seconds: float, hero: Vector2) -> Spot:
	if _had_early or seconds < EARLY_AT:
		return null
	_had_early = true
	return put(SHRINE, _map.open_place(hero, EARLY_AWAY.x, EARLY_AWAY.y, _luck))


## What an arrow may show: a fire only to who needs it.
func felt(hero: Vector2, kind: StringName) -> PackedVector2Array:
	var places := PackedVector2Array()
	for spot: Spot in near:
		if spot.kind == kind and not spot.is_used and spot.place.distance_to(hero) < FELT:
			places.append(spot.place)
	return places


## One more, for trying it out.
func put(kind: StringName, place: Vector2) -> Spot:
	var spot := Spot.new()
	spot.kind = kind
	spot.place = place
	_extra.append(spot)
	_cell = Vector2i.MAX  # look again
	return spot


func _fill(spot: Spot, is_inside: bool) -> void:
	spot.is_filling = is_inside
	var before := spot.charge
	var step := Horde.TICK / CHARGE_SECONDS
	spot.charge = clampf(spot.charge + (step if is_inside else -step * DRAINS), 0.0, 1.0)
	if not is_inside:
		return
	if spot.charge >= 1.0:
		spot.is_used = true
		spot.is_filling = false
		power = _powers[_luck.randi() % _powers.size()]
		power_left = power.seconds
		powered.emit(spot)
	elif int(spot.charge * CHARGE_SECONDS) > int(before * CHARGE_SECONDS) or before == 0.0:
		counted.emit(spot)


func _burn(spot: Spot, heals: bool) -> void:
	if heals:
		spot._until_heal -= Horde.TICK
		if spot._until_heal <= 0.0:
			spot._until_heal += 1.0
			healed.emit(spot, HEALS)
	if heals or spot.left < BURNS:
		spot.left -= Horde.TICK
		spot.is_used = spot.left <= 0.0


func _look_round(hero: Vector2) -> void:
	var cell := Vector2i((hero / _apart).floor())
	if cell == _cell:
		return
	_cell = cell
	near = _extra.duplicate()
	for row: int in range(-1, 2):
		for column: int in range(-1, 2):
			if is_patient and not _cells.has(cell + Vector2i(column, row)):
				continue
			var spot := _spot_in(cell + Vector2i(column, row))
			if spot != null:
				near.append(spot)


func _spot_in(cell: Vector2i) -> Spot:
	if not _cells.has(cell):
		_cells[cell] = _make_spot(cell)
	return _cells[cell]


func _has_spot(cell: Vector2i) -> bool:
	return _is_inside(cell) and _map.luck_for("spot", cell).randf() < _share


func _is_inside(cell: Vector2i) -> bool:
	return _map.edge.has_inside((Vector2(cell) + Vector2(0.5, 0.5)) * _apart)


func _make_spot(cell: Vector2i) -> Spot:
	var luck := _map.luck_for("spot", cell)
	if not _is_inside(cell) or luck.randf() >= _share:
		return null
	var total := 0.0
	for share: float in _kinds.values():
		total += share
	var ticket := luck.randf() * total
	var spot := Spot.new()
	for name: String in _kinds:
		spot.kind = StringName(name)
		ticket -= float(_kinds[name])
		if ticket < 0.0:
			break
	spot.place = _map.open_place((Vector2(cell) + Vector2(0.5, 0.5)) * _apart, 0.0, _apart * 0.4, luck)
	return null if spot.place.distance_to(Vector2(_map.start)) < FELT * 0.5 else spot
