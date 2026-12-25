class_name RoomView
extends Node3D
## Draws the room inside a dungeon: a floor with a rug in the middle, walls, pillars and banners, in the dark.
## The candles light it up until they break. The wall on our side is low, so it hides nothing.

const HIGH := 3  # metres
const LOW := 0.6  # the wall on our side
const RUG_TILES := Vector2i(5, 5)  # between its edges
const BANNER_TOP := 2.85
const DARK := 0.5
const STRENGTH := 2.1
const FLICKER := 0.08
const BARS_HIGH := 1.6  # metres
const BARS_SECONDS := 0.25
const OUT_SECONDS := 0.35  # how long the light of a broken candle takes to go
const MOST_CANDLES := 8  # as in the shader
const PILLARS := 8
const PILLAR_GLOW := 0.25  # you have to see them well
const MOONLIGHT := Color(0.62, 0.78, 1.0)
const NOTHING := Color("0d0a18")  # what lies behind the walls
const LIGHT := Color(0.58, 0.54, 0.7, 0.8)  ## the light of the hour in here; its alpha is the lantern

var _dungeon: Dungeon
var _stones := MeshInstance3D.new()
var _look := ShaderMaterial.new()
var _nothing := MeshInstance3D.new()
var _pillars: SpriteBatch
var _banners := Banners.new(0.3)
var _bars := MeshInstance3D.new()  # in the doorway
var _bars_look := ShaderMaterial.new()
var _down: float = 1.0  # how far the bars are in the floor
var _summons := SummonView.new()
var _burning := PackedFloat32Array()  # per candle inside: 1 while it burns, then down to 0
var _seconds: float = 0.0


func _init() -> void:
	_look.shader = DungeonView.SHADER
	_look.set_shader_parameter("picture", load(DungeonView.ART + "tiles.png"))
	_look.set_shader_parameter("dark", DARK)
	_look.set_shader_parameter("strength", STRENGTH)
	_stones.material_override = _look
	var plane := PlaneMesh.new()
	plane.size = Vector2(300.0, 300.0)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = NOTHING
	_nothing.mesh = plane
	_nothing.material_override = paint
	_bars_look.shader = DungeonView.GATE_SHADER
	_bars_look.set_shader_parameter("picture", load(DungeonView.ART + "bars.png"))
	_bars_look.set_shader_parameter("from_floor", true)
	var door := QuadMesh.new()
	door.size = Vector2(DungeonRoom.DOOR_WIDE, BARS_HIGH)
	_bars.mesh = door
	_bars.material_override = _bars_look
	for part: GeometryInstance3D in [_nothing, _stones, _banners, _bars, _summons]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
	hide()


func use(dungeon: Dungeon) -> void:
	_dungeon = dungeon
	var room := dungeon.room
	var look := dungeon.look
	_look.set_shader_parameter("tint", look.tint)
	_look.set_shader_parameter("tint_part", look.part)
	var middle := room.door().x
	var back := float(room.area.position.y)
	_nothing.position = Vector3(middle, -0.1, back)
	_bars.position = Vector3(middle, BARS_HIGH / 2.0, room.area.end.y + 0.5)
	_down = 1.0
	_burning.resize(MOST_CANDLES)
	_burning.fill(1.0)
	_banners.hang(PackedFloat32Array([middle - 6.0, middle - 2.5, middle + 2.5, middle + 6.0]), BANNER_TOP, back, look.banner)
	_put_pillars(room, dungeon)
	_build(room)


## Call it once a frame.
func show_room(delta: float) -> void:
	if not visible:
		return
	_seconds += delta
	_down = move_toward(_down, 0.0 if _dungeon.room.is_closed else 1.0, delta / BARS_SECONDS)
	_bars_look.set_shader_parameter("risen", _down)
	_summons.show_coming(_dungeon.fight.coming)
	var lights := PackedVector4Array()
	for candle: Dungeon.Candle in _dungeon.candles:
		if not candle.is_inside or lights.size() == MOST_CANDLES:
			continue
		var number := lights.size()
		_burning[number] = move_toward(_burning[number], 0.0 if candle.is_broken else 1.0, delta / OUT_SECONDS)
		var flicker := 1.0 + FLICKER * sin(_seconds * 7.0 + number * 2.1) * sin(_seconds * 2.9 + number)
		lights.append(Vector4(candle.place.x, candle.place.y, _burning[number] * flicker, 0.0))
	lights.resize(MOST_CANDLES)
	_look.set_shader_parameter("candles", lights)


## The cold light of the Gravekeeper's lantern on the stones.
func light_lantern(place: Vector3, shine: float) -> void:
	_look.set_shader_parameter("cold_light", Vector3(place.x, place.z, shine))


## Flat pictures, like the trees outside, in the colour of the stones.
func _put_pillars(room: DungeonRoom, dungeon: Dungeon) -> void:
	if _pillars == null:
		var pictures: Dictionary = {}
		for look: Dungeon.Look in dungeon.looks:
			pictures[look.id] = _coloured(load(DungeonView.ART + "pillar.png"), look)
		_pillars = SpriteBatch.new(SpriteSheet.new(pictures), PILLARS)
		_pillars.let_glow(PILLAR_GLOW)
		add_child(_pillars)
	_pillars.multimesh.visible_instance_count = 0
	for pillar: Vector2i in room.pillars:
		_pillars.add(dungeon.look.id, Vector3(pillar.x + 0.5, 0.0, pillar.y + 0.9))


## The same as the shader does with the stones.
static func _coloured(picture: Texture2D, look: Dungeon.Look) -> ImageTexture:
	var image := picture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			var colour := image.get_pixel(x, y)
			var light := (colour.r * 0.3 + colour.g * 0.55 + colour.b * 0.15) * 1.25
			var stone := Color(look.tint.r * light, look.tint.g * light, look.tint.b * light)
			image.set_pixel(x, y, Color(colour.lerp(stone, look.part), colour.a))
	return ImageTexture.create_from_image(image)


func _build(room: DungeonRoom) -> void:
	var stone := StoneMesh.new()
	var area := room.area
	var left := float(area.position.x)
	var right := float(area.end.x)
	var back := float(area.position.y)
	var front := float(area.end.y)
	var doorway := room.doorway()
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(area)
	for row: int in range(area.position.y, area.end.y):
		for column: int in range(area.position.x, area.end.x):
			var worn := luck.randf_range(0.82, 1.0)
			stone.flat(column, row, 0.0, StoneMesh.FLOOR, Color(worn, worn, worn))
		for high: int in HIGH:
			for x: float in [left, right]:
				stone.side(x, row, high, 1.0, StoneMesh.HIGH_WALL if high > 0 else StoneMesh.WALL)
	for column: int in range(area.position.x, area.end.x):
		for high: int in HIGH:
			stone.face(column, back, high, 1.0, StoneMesh.HIGH_WALL if high > 0 else StoneMesh.WALL, StoneMesh.FRONT_LIGHT)
		stone.flat(column, back - 1.0, HIGH, StoneMesh.TOP, StoneMesh.TOP_LIGHT)
		if doorway.has_point(Vector2i(column, area.end.y)):  # the light of the night falls in
			stone.flat(column, front, 0.0, StoneMesh.FLOOR, MOONLIGHT)
			continue
		stone.flat(column, front, LOW, StoneMesh.TOP, StoneMesh.TOP_LIGHT)
		stone.face(column, front + 1.0, 0.0, LOW, StoneMesh.HIGH_WALL, StoneMesh.SIDE_LIGHT)
	for x: float in [left - 1.0, right]:
		for row: int in range(area.position.y - 1, area.end.y + 1):
			stone.flat(x, row, HIGH, StoneMesh.TOP, StoneMesh.TOP_LIGHT)
		for high: int in HIGH:
			stone.face(x, front + 1.0, high, 1.0, StoneMesh.HIGH_WALL, StoneMesh.SIDE_LIGHT)
	_lay_rug(stone, Rect2(area).get_center())
	_stones.mesh = stone.finish()
	_stones.custom_aabb = AABB(Vector3(left, 0.0, back), Vector3(right - left, 5.0, front - back)).grow(3.0)


func _lay_rug(stone: StoneMesh, middle: Vector2) -> void:
	var size := Vector2(RUG_TILES) + Vector2.ONE * StoneMesh.RUG_EDGE / StoneMesh.TILE * 2.0
	var y := middle.y - size.y / 2.0
	for row: int in RUG_TILES.y + 2:
		var down := _rug_part(row, RUG_TILES.y)
		var x := middle.x - size.x / 2.0
		for column: int in RUG_TILES.x + 2:
			var along := _rug_part(column, RUG_TILES.x)
			var part := Rect2(StoneMesh.RUG + Vector2(along.x, down.x), Vector2(along.y, down.y))
			stone.flat_part(Rect2(x, y, along.y / StoneMesh.TILE, down.y / StoneMesh.TILE), StoneMesh.CARPET_HIGH, part,
				StoneMesh.FRONT_LIGHT)
			x += along.y / StoneMesh.TILE
		y += down.y / StoneMesh.TILE


## Where this piece of the rug begins in its picture, and how long it is, in pixels.
static func _rug_part(number: int, between: int) -> Vector2:
	if number == 0:
		return Vector2(0.0, StoneMesh.RUG_EDGE)
	if number > between:
		return Vector2(StoneMesh.RUG_EDGE + StoneMesh.TILE, StoneMesh.RUG_EDGE)
	return Vector2(StoneMesh.RUG_EDGE, StoneMesh.TILE)
