class_name EnemyKind
extends RefCounted
## One kind of enemy, read from data/enemies.json.

const FILE := "res://data/enemies.json"

var id: StringName
var share: int = 1  ## how many of these in a test crowd; the waves have their own mix
var health: int = 1
var cloves: int = 1  ## what the clove it drops is worth
var damage: int = 1  ## hearts the hero loses when it touches them
var speed: float = 1.0  ## metres per second, on average
var radius: float = 0.5  ## metres; enemies keep this far apart
var hops: bool = false  ## moves in hops: ground, jump, fall. Otherwise it slides, using all its pictures in turn
var step_seconds: float = 1.0  ## how long one hop or one round of pictures takes
var pictures: Array[StringName] = []


static func load_all() -> Array[EnemyKind]:
	var kinds: Array[EnemyKind] = []
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for entry: Dictionary in data.enemies:
		var kind := EnemyKind.new()
		kind.id = StringName(entry.id)
		kind.share = int(entry.share)
		kind.health = int(entry.health)
		kind.cloves = int(entry.cloves)
		kind.damage = int(entry.damage)
		kind.speed = entry.speed
		kind.radius = entry.radius
		kind.hops = entry.hops
		kind.step_seconds = entry.step_seconds
		for picture: String in entry.pictures:
			kind.pictures.append(StringName(picture))
		kinds.append(kind)
	return kinds
