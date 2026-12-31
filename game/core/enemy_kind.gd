class_name EnemyKind
extends RefCounted
## One kind of enemy, read from data/enemies.json.

const FILE := "res://data/enemies.json"
const GIANT := 2.0  # times as big, on a day of giants
const GIANT_KING := 1.4  # who is big already
const GIANT_RADIUS := 1.6
const GIANT_HEALTH := 1.8
const GIANT_CLOVES := 2
const GIANT_DAMAGE := 1.1

var id: StringName
var size: float = 1.0  ## times its pictures
var share: int = 1  ## how many of these in a test crowd; the waves have their own mix
var health: int = 1
var cloves: int = 1  ## what the clove it drops is worth
var damage: int = 1  ## to the hero, when it touches them
var speed: float = 1.0  ## metres per second, on average
var radius: float = 0.5  ## metres; enemies keep this far apart
var moves: StringName = &"walk"  ## walk; dig (walks, and goes under the ground); or for those that fly: cross (straight over) dive (circles and dives) or hover (a boss that is moved by its own rules); ghost (straight on, through rock) or swarm (whirls round the hero and darts in); leap (sits, and leaps like a frog); stand is for things that break
var blocks: bool = false  ## stops thrown things and lines, for those behind it
var pushed: float = 1.0  ## the part of a push that works on it
var hops: bool = false  ## moves in hops: ground, jump, fall. Otherwise it slides, using all its pictures in turn
var floats: bool = false  ## drifts a little up and down, just above the ground
var step_seconds: float = 1.0  ## how long one hop or one round of pictures takes
var has_chest: bool = false  ## leaves a chest when it dies
var name: String = ""  ## only bosses have one
var is_boss: bool = false  ## nobody can push it aside, it wades through water, and it never loses the hero
var is_wooden: bool = false  ## an axe goes through it twice as well
var has_fog: bool = false  ## fog flows round its face
var shakes: bool = false  ## a big one: it shakes when it is hit, instead of turning white
var pictures: Array[StringName] = []
var looks_left: bool = false  ## in its pictures; it is mirrored when the hero is on its right
var stomp: int = 0  ## heavy steps: how many pixels it drops as a foot lands, twice in every round of pictures
var hurt_picture: StringName = &""  ## its face now and then when it is hit, instead of turning white, and when it falls
var ready_seconds: float = 0.5  ## how long a diving one shows itself before it dives
var splits_into: StringName = &""  ## two of these are left when it dies
var lays_webs: bool = false  ## runs round the hero first, and leaves webs
var wades: float = 0.6  ## times its speed in shallow water
var swims: bool = false  ## deep water doesn't stop it
var from_water: bool = false  ## comes up out of the water near the hero, if there is any
var leaves_spores: bool = false  ## swells up and bursts into a poisonous cloud when it dies
var other_pictures: Array[StringName] = []  ## while it swims, or leaps
var dazed_picture: StringName = &""  ## shown while a boss lies on the ground
var ready_picture: StringName = &""  ## shown just before it dives or bites, or while a boss attacks


## The number of the kind with this name, or -1.
static func find(kinds: Array[EnemyKind], wanted: StringName) -> int:
	return kinds.find_custom(func(kind: EnemyKind) -> bool: return kind.id == wanted)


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
		kind.moves = StringName(entry.get("moves", "walk"))
		kind.blocks = entry.get("blocks", false)
		kind.pushed = entry.get("pushed", 1.0)
		kind.ready_picture = StringName(entry.get("ready_picture", ""))
		kind.ready_seconds = entry.get("ready_seconds", 0.5)
		kind.splits_into = StringName(entry.get("splits_into", ""))
		kind.lays_webs = entry.get("lays_webs", false)
		kind.wades = entry.get("wades", 0.6)
		kind.swims = entry.get("swims", false)
		kind.from_water = entry.get("from_water", false)
		kind.leaves_spores = entry.get("leaves_spores", false)
		for picture: String in entry.get("other_pictures", []):
			kind.other_pictures.append(StringName(picture))
		kind.dazed_picture = StringName(entry.get("dazed_picture", ""))
		kind.stomp = int(entry.get("stomp", 0))
		kind.hurt_picture = StringName(entry.get("hurt_picture", ""))
		kind.has_chest = entry.get("has_chest", false)
		kind.name = entry.get("name", "")
		kind.is_boss = entry.get("is_boss", false)
		kind.is_wooden = entry.get("is_wooden", false)
		kind.hops = entry.hops
		kind.shakes = entry.get("shakes", false)
		kind.has_fog = entry.get("has_fog", false)
		kind.floats = entry.get("floats", false)
		kind.looks_left = entry.get("looks_left", false)
		kind.step_seconds = entry.step_seconds
		for picture: String in entry.pictures:
			kind.pictures.append(StringName(picture))
		kinds.append(kind)
	return kinds


## All of them, but for bosses and things. None: as they always are.
static func grow(kinds: Array[EnemyKind], are_giants: bool) -> void:
	var usual := load_all()
	for number: int in kinds.size():
		var kind := kinds[number]
		var is_giant := are_giants and not kind.is_boss and not kind.stands()
		kind.size = 1.0 if not is_giant else GIANT_KING if kind.has_chest else GIANT
		kind.radius = usual[number].radius * (1.0 if not is_giant else GIANT_KING if kind.has_chest else GIANT_RADIUS)
		kind.health = roundi(usual[number].health * (GIANT_HEALTH if is_giant else 1.0))
		kind.cloves = usual[number].cloves * (GIANT_CLOVES if is_giant else 1)
		kind.damage = roundi(usual[number].damage * (GIANT_DAMAGE if is_giant else 1.0))


func flies() -> bool:
	return moves not in [&"walk", &"dig", &"stand", &"leap"]


## What it looks like as it dies.
func last_picture() -> StringName:
	return hurt_picture if hurt_picture != &"" else pictures[0]


## Not an enemy, but a thing that breaks. It doesn't move, hurt or count, and nobody aims at it first.
func stands() -> bool:
	return moves == &"stand"
