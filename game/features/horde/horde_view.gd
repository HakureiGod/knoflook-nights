class_name HordeView
extends SpriteBatch
## Draws the horde: writes every enemy's place and picture into one list and hands it over in one go.

const ART := "res://assets/art/enemies/"
const FLOATS := 16  # per enemy: 12 for its place, 4 for its picture
const HOP_HEIGHT := 0.9
const FLY_HEIGHT := 0.2
const FLAP_HEIGHT := 0.15
const FLOAT_HEIGHT := 0.12
const SWIM_HEIGHT := 0.2  # those pictures have the water in them already
const PIXEL := 1.0 / 16.0  # metres
const HURT_SECONDS := 0.2  # how long a hurt face stays
const IN_ROCK := 1024.0  # added to y: drawn in front of the rock it is in
const GHOST := 2048.0  # added to y: half see-through as well
const HURT_AGAIN := 1.1  # from one to the next: weapons hit so often that it would never go away

var boss_height: float = 0.0  ## metres, for one that hovers

var boss_sunk: float = 0.0  ## 0 to 1: how far a boss is in the floor

var _horde: Horde
var _stomps := PackedInt32Array()
var _hurt: Array[Color] = []  # per kind: its hurt face
var _has_hurt: Array[bool] = []
var _since_hurt: float = INF  # only bosses have that face, and there is never more than one
var _numbers := PackedFloat32Array()
var _hops: Array[bool] = []
var _flies: Array[bool] = []
var _shakes: Array[bool] = []
var _sinks := PackedInt32Array()  # per kind: how many pixels can go into the floor
var _heights := PackedInt32Array()  # per kind, in pixels
var _floats: Array[bool] = []
var _hovers: Array[bool] = []
var _ghosts: Array[bool] = []
var _ready: Array[Color] = []  # per kind: its picture just before a dive
var _dazed: Array[Color] = []
var _first_picture := PackedInt32Array()  # per kind: its first picture in _pictures
var _picture_count := PackedInt32Array()
var _sizes := PackedFloat32Array()  # per kind; empty while everyone is as big as their picture
var _others := PackedInt32Array()  # per kind: how many pictures come after those, for when it swims or leaps
var _pictures: Array[Color] = []
var _mirrored := PackedInt32Array()  # per kind: how much further its pictures that look right are, or 0


func _init(horde: Horde, kinds: Array[EnemyKind], room: int) -> void:
	var textures: Dictionary = {}
	for kind: EnemyKind in kinds:
		for picture: StringName in kind.pictures + kind.other_pictures:
			textures[picture] = load(ART + picture + ".png")
			if kind.looks_left:
				textures[_right(picture)] = _mirror(textures[picture])
		if kind.ready_picture != &"":
			textures[kind.ready_picture] = load(ART + kind.ready_picture + ".png")
		if kind.dazed_picture != &"":
			textures[kind.dazed_picture] = load(ART + kind.dazed_picture + ".png")
		if kind.hurt_picture != &"":
			textures[kind.hurt_picture] = load(ART + kind.hurt_picture + ".png")
	super(SpriteSheet.new(textures), room)
	_horde = horde
	for kind: EnemyKind in kinds:
		_hops.append(kind.hops)
		_flies.append(kind.flies())
		_floats.append(kind.floats)
		_hovers.append(kind.moves == &"hover")
		_stomps.append(kind.stomp)
		_ghosts.append(kind.moves == &"ghost")
		_shakes.append(kind.shakes)
		_sinks.append((textures[kind.pictures[0]] as Texture2D).get_height() - 1 if kind.is_boss and kind.floats else 0)
		_heights.append((textures[kind.pictures[0]] as Texture2D).get_height())
		_has_hurt.append(kind.hurt_picture != &"")
		var hurt := Color() if kind.hurt_picture == &"" else _sheet.shader_place(kind.hurt_picture)
		hurt.a += SpriteSheet.FLASH
		_hurt.append(hurt)
		var winds_up := Color() if kind.ready_picture == &"" else _sheet.shader_place(kind.ready_picture)
		winds_up.r += SpriteSheet.FLASH * float(kind.has_fog)
		_ready.append(winds_up)
		var dazed := Color() if kind.dazed_picture == &"" else _sheet.shader_place(kind.dazed_picture)
		dazed.a += SpriteSheet.FLASH
		_dazed.append(dazed)
		_first_picture.append(_pictures.size())
		_picture_count.append(kind.pictures.size())
		_others.append(kind.other_pictures.size())
		var all := kind.pictures + kind.other_pictures
		_mirrored.append(all.size() if kind.looks_left else 0)
		if kind.looks_left:
			all.append_array(all.map(_right))
		for picture: StringName in all:
			var place := _sheet.shader_place(picture)
			if kind.flies() or kind.is_boss or (kind.stands() and not kind.shakes):  # a sleeping tree stays as dark as the others
				place.r += SpriteSheet.FLASH * float(kind.has_fog)
				place.a += SpriteSheet.FLASH  # clear in the dark: they come fast, or are worth seeing
			_pictures.append(place)
	_numbers.resize(room * FLOATS)
	for i: int in room:  # no turning or scaling; that never changes
		_numbers[i * FLOATS] = 1.0
		_numbers[i * FLOATS + 5] = 1.0
		_numbers[i * FLOATS + 10] = 1.0


## After EnemyKind.grow().
func use_sizes(kinds: Array[EnemyKind]) -> void:
	_sizes.clear()
	if kinds.any(func(kind: EnemyKind) -> bool: return kind.size != 1.0):
		for kind: EnemyKind in kinds:
			_sizes.append(kind.size)
		return
	for at: int in range(0, _numbers.size(), FLOATS):
		_show_size(at, 1.0)


func _show_size(at: int, big: float) -> void:
	_numbers[at] = big
	_numbers[at + 5] = big
	_numbers[at + 10] = big


static func _right(picture: StringName) -> StringName:
	return StringName(picture + "_right")


static func _mirror(picture: Texture2D) -> Texture2D:
	var image := picture.get_image()
	image.flip_x()
	return ImageTexture.create_from_image(image)


## The fog of the Nightmare: 0 is purple, 1 is red.
func colour_fog(anger: float) -> void:
	((multimesh.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("fog_anger", anger)


## How many pixels a heavy one is above its lowest point: it drops at once as a foot lands, and comes up
## slowly.
static func stomp_height(phase: float, drop: int) -> int:
	return mini(drop, int(fmod(phase * 2.0, 1.0) * 2.0 * drop))


## between: how far we are from the last tick (0) to the next (1). hero_x: where they look.
func show_horde(between: float, hero_x: float = -INF) -> void:
	var x := _horde.x
	var z := _horde.z
	var old_x := _horde.old_x
	var old_z := _horde.old_z
	var kinds := _horde.kind
	var phases := _horde.phase
	var flashes := _horde.flash
	var moods := _horde.mood
	var rising := _horde.rising
	var at := 0
	_since_hurt += get_process_delta_time() if is_inside_tree() else 0.0
	for i: int in _horde.count:
		var kind := kinds[i]
		var phase := phases[i]
		var height := 0.0
		var picture := 0
		var shake := 0.0
		if not _hops[kind]:
			picture = int(phase * _picture_count[kind])
			if _stomps[kind] > 0 and moods[i] != Flight.READY:
				height = stomp_height(phase, _stomps[kind]) * PIXEL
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
		if _others[kind] > 0 and (moods[i] == Flight.SWIM or moods[i] == Flight.DIVE):
			picture = _picture_count[kind] + int(phase * _others[kind]) % _others[kind]
			if not _hovers[kind]:
				height = SWIM_HEIGHT if moods[i] == Flight.SWIM else Leaps.height(phase)
		if _mirrored[kind] > 0 and hero_x > x[i]:
			picture += _mirrored[kind]
		var place := _pictures[_first_picture[kind] + picture]
		if moods[i] == Flight.DAZED:
			place = _dazed[kind]
		elif moods[i] == Flight.READY:
			place = _ready[kind]
			place.a += SpriteSheet.FLASH
		elif _has_hurt[kind]:
			if flashes[i] > 0.0 and _since_hurt > HURT_AGAIN:
				_since_hurt = 0.0
			if _since_hurt < HURT_SECONDS:
				place = _hurt[kind]
				shake = PIXEL * (1.0 if fmod(_since_hurt, 0.1) < 0.05 else -1.0)
		if _shakes[kind] and flashes[i] > 0.0:
			shake = PIXEL if flashes[i] > Horde.FLASH_SECONDS / 2.0 else -PIXEL
		if _sinks[kind] > 0 and boss_sunk > 0.0:  # only its upper part is left
			place.a -= int(boss_sunk * _sinks[kind])
		elif rising[i] != 0.0:  # only its head
			height = 0.0
			var hidden := rising[i] / Diggers.RISING if rising[i] > 0.0 else 1.0 + rising[i] / Horde.SINKING
			place.a -= mini(int(hidden * _heights[kind]), _heights[kind] - 2)
		if _flies[kind] and _horde.is_in_rock(i):
			place.g += GHOST if _ghosts[kind] else IN_ROCK
		if not _sizes.is_empty():
			_show_size(at, _sizes[kind])
		_numbers[at + 3] = old_x[i] + (x[i] - old_x[i]) * between + shake
		_numbers[at + 7] = height
		_numbers[at + 11] = old_z[i] + (z[i] - old_z[i]) * between
		_numbers[at + 12] = place.r
		_numbers[at + 13] = place.g
		# A giant that turns white with every hit would hurt the eyes.
		_numbers[at + 14] = place.b if flashes[i] <= 0.0 or _hovers[kind] or _has_hurt[kind] or _shakes[kind] else place.b + SpriteSheet.FLASH
		if flashes[i] <= 0.0 and _horde.is_frozen(i):
			_numbers[at + 14] = -place.b  # ice
		_numbers[at + 15] = place.a
		at += FLOATS
	multimesh.visible_instance_count = _horde.count
	if _horde.count > 0:
		multimesh.buffer = _numbers
