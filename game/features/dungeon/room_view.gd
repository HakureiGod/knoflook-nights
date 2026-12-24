class_name RoomView
extends Node3D
## Draws the room inside a dungeon: a floor with a carpet and a rug, walls, pillars, candles and banners, in the
## dark. The wall on our side is low, so it hides nothing.

const HIGH := 3  # metres
const LOW := 0.6  # the wall on our side
const PILLAR_WIDE := 0.875  # metres: 14 pixels
const PILLAR_HIGH := 2
const RUG_TILES := Vector2i(5, 3)  # between its edges
const RUG_FROM_WALL := 1.5  # metres
const DARK := 0.5
const PILLAR_DARK := 0.85  # you have to see them well
const REACH := 5.5  # metres, of a candle
const STRENGTH := 2.1
const FLICKER := 0.07
const MOONLIGHT := Color(0.62, 0.78, 1.0)
const NOTHING := Color("0d0a18")  # what lies behind the walls
const LIGHT := Color(0.58, 0.54, 0.7, 0.8)  ## the light of the hour in here; its alpha is the lantern

var _stones := MeshInstance3D.new()
var _look := ShaderMaterial.new()
var _nothing := MeshInstance3D.new()
var _candles := Candles.new(16)
var _banners := Banners.new(0.3)
var _seconds: float = 0.0


func _init() -> void:
	_look.shader = DungeonView.SHADER
	_look.set_shader_parameter("picture", load(DungeonView.ART + "tiles.png"))
	_stones.material_override = _look
	var plane := PlaneMesh.new()
	plane.size = Vector2(300.0, 300.0)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = NOTHING
	_nothing.mesh = plane
	_nothing.material_override = paint
	for part: GeometryInstance3D in [_nothing, _stones, _candles, _banners]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
	hide()


func use(room: DungeonRoom, look: Dungeon.Look) -> void:
	_look.set_shader_parameter("tint", look.tint)
	_look.set_shader_parameter("tint_part", look.part)
	var middle := room.door().x
	var back := float(room.area.position.y)
	_nothing.position = Vector3(middle, -0.1, back)
	var places := _candle_places(room)
	_candles.put(places)
	_banners.hang(PackedFloat32Array([middle - 6.0, middle - 2.5, middle + 2.5, middle + 6.0]), back, look.banner)
	_build(room, places)


## Call it once a frame.
func show_room(delta: float) -> void:
	if not visible:
		return
	_seconds += delta
	_candles.flicker(delta)
	_look.set_shader_parameter("strength", STRENGTH + FLICKER * sin(_seconds * 5.0) * sin(_seconds * 2.3))


func _candle_places(room: DungeonRoom) -> PackedVector2Array:
	var places := PackedVector2Array()
	var area := Rect2(room.area)
	for side: float in [-1.0, 1.0]:
		places.append(Vector2(room.door().x + side * 4.2, area.position.y + 0.5))
		places.append(Vector2(room.door().x + side * 1.6, area.end.y - 0.4))
		for part: float in [0.3, 0.65]:
			places.append(Vector2(area.get_center().x + side * (area.size.x / 2.0 - 0.5), area.position.y + area.size.y * part))
	return places


func _build(room: DungeonRoom, candles: PackedVector2Array) -> void:
	var stone := StoneMesh.new()
	stone.candles = candles
	stone.dark = DARK
	stone.candle_reach = REACH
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
		if not doorway.has_point(Vector2i(column, area.end.y)):
			stone.flat(column, front, LOW, StoneMesh.TOP, StoneMesh.TOP_LIGHT)
			stone.face(column, front + 1.0, 0.0, LOW, StoneMesh.HIGH_WALL, StoneMesh.SIDE_LIGHT)
	for x: float in [left - 1.0, right]:
		for row: int in range(area.position.y - 1, area.end.y + 1):
			stone.flat(x, row, HIGH, StoneMesh.TOP, StoneMesh.TOP_LIGHT)
		for high: int in HIGH:
			stone.face(x, front + 1.0, high, 1.0, StoneMesh.HIGH_WALL, StoneMesh.SIDE_LIGHT)
	_lay_carpet(stone, room)
	stone.dark = PILLAR_DARK
	for pillar: Vector2i in room.pillars:
		_put_pillar(stone, Vector2(pillar) + Vector2(0.5, 0.5))
	_stones.mesh = stone.finish()
	_stones.custom_aabb = AABB(Vector3(left, 0.0, back), Vector3(right - left, 5.0, front - back)).grow(3.0)


## From the door to the rug at the other end. The light of the night falls in through the door.
func _lay_carpet(stone: StoneMesh, room: DungeonRoom) -> void:
	var edge := StoneMesh.RUG_EDGE / StoneMesh.TILE
	var middle := room.door().x
	var rug := Rect2(middle - RUG_TILES.x / 2.0 - edge, room.area.position.y + RUG_FROM_WALL,
		RUG_TILES.x + edge * 2.0, RUG_TILES.y + edge * 2.0)
	for row: int in range(ceili(rug.end.y) - 1, room.area.end.y + 1):
		var is_doorway := row == room.area.end.y
		for column: int in DungeonRoom.DOOR_WIDE:
			stone.flat(room.doorway().position.x + column, row, StoneMesh.CARPET_HIGH, StoneMesh.CARPET + Vector2(column * 16.0, 0.0),
				MOONLIGHT if is_doorway else StoneMesh.FRONT_LIGHT)
	var y := rug.position.y
	for row: int in RUG_TILES.y + 2:
		var down := _rug_part(row, RUG_TILES.y)
		var x := rug.position.x
		for column: int in RUG_TILES.x + 2:
			var along := _rug_part(column, RUG_TILES.x)
			var part := Rect2(StoneMesh.RUG + Vector2(along.x, down.x), Vector2(along.y, down.y))
			stone.flat_part(Rect2(x, y, along.y / StoneMesh.TILE, down.y / StoneMesh.TILE), StoneMesh.CARPET_HIGH * 2.0, part, StoneMesh.FRONT_LIGHT)
			x += along.y / StoneMesh.TILE
		y += down.y / StoneMesh.TILE


## Where this piece of the rug begins in its picture, and how long it is, in pixels.
static func _rug_part(number: int, between: int) -> Vector2:
	if number == 0:
		return Vector2(0.0, StoneMesh.RUG_EDGE)
	if number > between:
		return Vector2(StoneMesh.RUG_EDGE + StoneMesh.TILE, StoneMesh.RUG_EDGE)
	return Vector2(StoneMesh.RUG_EDGE, StoneMesh.TILE)


func _put_pillar(stone: StoneMesh, middle: Vector2) -> void:
	var half := PILLAR_WIDE / 2.0
	for high: int in PILLAR_HIGH:
		stone.face_part(Rect2(middle.x - half, high, PILLAR_WIDE, 1.0), middle.y + half, StoneMesh.PILLAR, StoneMesh.FRONT_LIGHT)
		for x: float in [middle.x - half, middle.x + half]:
			stone.side_part(x, Rect2(middle.y - half, high, PILLAR_WIDE, 1.0), StoneMesh.PILLAR, StoneMesh.SIDE_LIGHT)
	stone.flat_part(Rect2(middle - Vector2(half, half), Vector2(PILLAR_WIDE, PILLAR_WIDE)), PILLAR_HIGH,
		Rect2(StoneMesh.TOP, Vector2(16.0, 16.0)), StoneMesh.FRONT_LIGHT)
