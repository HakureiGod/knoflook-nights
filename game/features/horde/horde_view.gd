class_name HordeView
extends SpriteBatch
## Draws the horde: writes every enemy's place and picture into one list and hands it over in one go.

const ART := "res://assets/art/enemies/"
const FLOATS := 16  # per enemy: 12 for its place, 4 for its picture
const HOP_HEIGHT := 0.9
const FLY_HEIGHT := 0.2
const FLAP_HEIGHT := 0.15
const FLOAT_HEIGHT := 0.12

var boss_height: float = 0.0  ## metres, for one that hovers

var _horde: Horde
var _numbers := PackedFloat32Array()
var _hops: Array[bool] = []
var _flies: Array[bool] = []
var _floats: Array[bool] = []
var _hovers: Array[bool] = []
var _ready: Array[Color] = []  # per kind: its picture just before a dive
var _first_picture := PackedInt32Array()  # per kind: its first picture in _pictures
var _picture_count := PackedInt32Array()
var _pictures: Array[Color] = []


func _init(horde: Horde, kinds: Array[EnemyKind], room: int) -> void:
	var textures: Dictionary = {}
	for kind: EnemyKind in kinds:
		for picture: StringName in kind.pictures:
			textures[picture] = load(ART + picture + ".png")
		if kind.ready_picture != &"":
			textures[kind.ready_picture] = load(ART + kind.ready_picture + ".png")
	super(SpriteSheet.new(textures), room)
	_horde = horde
	for kind: EnemyKind in kinds:
		_hops.append(kind.hops)
		_flies.append(kind.flies())
		_floats.append(kind.floats)
		_hovers.append(kind.moves == &"hover")
		var ready := Color() if kind.ready_picture == &"" else _sheet.shader_place(kind.ready_picture)
		ready.r += SpriteSheet.FLASH * float(kind.has_fog)
		_ready.append(ready)
		_first_picture.append(_pictures.size())
		_picture_count.append(kind.pictures.size())
		for picture: StringName in kind.pictures:
			var place := _sheet.shader_place(picture)
			if kind.flies() or kind.is_boss or kind.stands():
				place.r += SpriteSheet.FLASH * float(kind.has_fog)
				place.a += SpriteSheet.FLASH  # clear in the dark: they come fast, or are worth seeing
			_pictures.append(place)
	_numbers.resize(room * FLOATS)
	for i: int in room:  # no turning or scaling; that never changes
		_numbers[i * FLOATS] = 1.0
		_numbers[i * FLOATS + 5] = 1.0
		_numbers[i * FLOATS + 10] = 1.0


## The fog of the Nightmare: 0 is purple, 1 is red.
func colour_fog(anger: float) -> void:
	((multimesh.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("fog_anger", anger)


## between: how far we are from the last tick (0) to the next (1).
func show_horde(between: float) -> void:
	var x := _horde.x
	var z := _horde.z
	var old_x := _horde.old_x
	var old_z := _horde.old_z
	var kinds := _horde.kind
	var phases := _horde.phase
	var flashes := _horde.flash
	var moods := _horde.mood
	var at := 0
	for i: int in _horde.count:
		var kind := kinds[i]
		var phase := phases[i]
		var height := 0.0
		var picture := 0
		if not _hops[kind]:
			picture = int(phase * _picture_count[kind])
			if _hovers[kind]:
				height = boss_height
			elif _flies[kind]:
				height = FLY_HEIGHT + sin(phase * TAU) * FLAP_HEIGHT
			elif _floats[kind]:
				height = FLOAT_HEIGHT * (1.0 + sin(phase * TAU))
		elif phase > Horde.GROUND_PART:
			var air := (phase - Horde.GROUND_PART) / (1.0 - Horde.GROUND_PART)
			height = 4.0 * air * (1.0 - air) * HOP_HEIGHT
			picture = 1 if air < 0.55 else 2
		var place := _pictures[_first_picture[kind] + picture]
		if moods[i] == Flight.READY:
			place = _ready[kind]
			place.a += SpriteSheet.FLASH
		_numbers[at + 3] = old_x[i] + (x[i] - old_x[i]) * between
		_numbers[at + 7] = height
		_numbers[at + 11] = old_z[i] + (z[i] - old_z[i]) * between
		_numbers[at + 12] = place.r
		_numbers[at + 13] = place.g
		# A giant that turns white with every hit would hurt the eyes.
		_numbers[at + 14] = place.b if flashes[i] <= 0.0 or _hovers[kind] else place.b + SpriteSheet.FLASH
		_numbers[at + 15] = place.a
		at += FLOATS
	multimesh.visible_instance_count = _horde.count
	if _horde.count > 0:
		multimesh.buffer = _numbers
