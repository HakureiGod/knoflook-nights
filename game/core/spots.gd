class_name Spots
extends RefCounted
## The special spots of the world: shrines and campfires (Layout says where). Each works once. A shrine gives a power to who stands in its circle long enough. A campfire heals who sits in its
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
const NEAR := 60.0  # metres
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
var all: Array[Spot] = []
var near: Array[Spot] = []  ## those round the hero

var _luck := RandomNumberGenerator.new()
var _powers: Array[Power] = []


func _init(luck_seed: int = 1) -> void:
	_luck.seed = luck_seed
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for entry: Dictionary in data.powers:
		var one := Power.new()
		one.id = StringName(entry.id)
		one.text = entry.text
		one.icon = entry.icon
		one.boosts = StringName(entry.boosts)
		one.part = entry.part
		one.seconds = entry.seconds
		_powers.append(one)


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


## What an arrow may show: a fire only to who needs it.
func felt(hero: Vector2, kind: StringName) -> PackedVector2Array:
	var places := PackedVector2Array()
	for spot: Spot in near:
		if spot.kind == kind and not spot.is_used and spot.place.distance_to(hero) < FELT:
			places.append(spot.place)
	return places


func put(kind: StringName, place: Vector2) -> Spot:
	var spot := Spot.new()
	spot.kind = kind
	spot.place = place
	all.append(spot)
	near.append(spot)  # until it knows where the hero is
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
		_begin_power(_powers[_luck.randi() % _powers.size()], spot)
	elif int(spot.charge * CHARGE_SECONDS) > int(before * CHARGE_SECONDS) or before == 0.0:
		counted.emit(spot)


func _begin_power(next: Power, spot: Spot) -> void:
	power = next
	power_left = power.seconds
	powered.emit(spot)


## This power at once, without a shrine: only to try it.
func give(wanted: Power, place: Vector2) -> void:
	var spot := Spot.new()
	spot.kind = SHRINE
	spot.place = place
	_begin_power(wanted, spot)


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
	near = all.filter(func(spot: Spot) -> bool: return spot.place.distance_to(hero) < NEAR)
