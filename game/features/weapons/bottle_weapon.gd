class_name BottleWeapon
extends ThrownWeapon
## A bottle (or a whole cauldron) thrown into the biggest group in reach. It breaks and poisons everyone there.
## Its picture is assets/art/weapons/<id>.png.

const SQUARE := 1.5  # metres; so far apart people are still a group
const ACROSS := 14  # squares, with the hero in the middle
const ILL := 0.25  # somebody who is poisoned already counts for this much
const BOSS := 6.0

var _horde: Horde


func _init() -> void:
	_sound = &"glass"
	landed.connect(func(place: Vector2) -> void: _horde.poison_at(place, kind))



func tick(horde: Horde, hero: Vector2) -> void:
	_horde = horde
	super(horde, hero)


## Somebody in the middle of the biggest group; for every next bottle of the same round another group.
func _pick(horde: Horde, hero: Vector2, number: int) -> int:
	var worth := PackedFloat32Array()
	worth.resize(ACROSS * ACROSS)
	var who := PackedInt32Array()  # somebody in that square
	who.resize(ACROSS * ACROSS)
	who.fill(-1)
	var corner := hero - Vector2.ONE * ACROSS * SQUARE / 2.0
	var far := kind.reach * kind.reach
	for i: int in horde.count:
		var away_x := horde.x[i] - hero.x
		var away_z := horde.z[i] - hero.y
		if away_x * away_x + away_z * away_z > far or horde.stands(i):
			continue
		var column := int((horde.x[i] - corner.x) / SQUARE)
		var row := int((horde.z[i] - corner.y) / SQUARE)
		if column < 0 or row < 0 or column >= ACROSS or row >= ACROSS:
			continue
		var square := row * ACROSS + column
		worth[square] += (BOSS if horde.is_boss(i) else 1.0) * (ILL if horde.is_poisoned(i) else 1.0)
		who[square] = i
	var taken: Array[int] = []
	var best := -1
	for turn: int in number + 1:
		var next := -1
		var most := 0.0
		for square: int in worth.size():
			if who[square] < 0 or taken.any(func(other: int) -> bool: return _is_beside(square, other)):
				continue
			var all := worth[square]
			for beside: int in [square - 1, square + 1, square - ACROSS, square + ACROSS]:
				if beside >= 0 and beside < worth.size() and _is_beside(square, beside):
					all += worth[beside] * 0.5
			if all > most:
				most = all
				next = square
		if next < 0:
			break
		taken.append(next)
		best = who[next]
	return best if best >= 0 else super(horde, hero, number)  # only things that break


static func _is_beside(one: int, other: int) -> bool:
	return absi(one % ACROSS - other % ACROSS) <= 1 and absi(one / ACROSS - other / ACROSS) <= 1
