class_name QueenWeapon
extends BeeWeapon
## A swarm with a Queen, the first of the bees. She stings kind.tip_part times as hard, and whoever she beats becomes a new
## bee, for kind.stay_seconds.
## Her pictures are assets/art/weapons/queen_bee_0.png and queen_bee_1.png.

const MOST_NEW := 10

var _royal := WeaponKind.new()
var _born := PackedVector2Array()  # places; they come when all the others have flown


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	_royal = kind.at_level(1)
	_royal.damage = roundi(kind.damage * kind.tip_part)
	_royal.damage_rest = kind.damage_rest


func _who() -> Array[StringName]:
	return [&"bees", &"queen_bee"]


func _hatch(place: Vector2, wait: float) -> Bee:
	var bee := super(place, wait)
	bee.is_queen = bees.is_empty()
	return bee


func _sting(bee: Bee, target: int, horde: Horde, hero: Vector2) -> void:
	if not bee.is_queen:
		super(bee, target, horde, hero)
		return
	var place := Vector2(horde.x[target], horde.z[target])
	var is_thing := horde.stands(target)
	if horde.hurt_one(target, hero, _royal) and not is_thing and bees.size() - _own < MOST_NEW and bees.size() < MOST:
		_born.append(place)


func tick(horde: Horde, hero: Vector2) -> void:
	super(horde, hero)
	for place: Vector2 in _born:
		var bee := _hatch(place, 0.3)
		bee.left = kind.stay_seconds
		bees.append(bee)
	_born.clear()
