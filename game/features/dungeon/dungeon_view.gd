class_name DungeonView
extends Node3D
## Draws the old building: walls of stone blocks with a gate, a carpet that comes out, candles and two banners.
## The tiles are those of the Dungeon in Knoflook Idle.

const ART := "res://assets/art/dungeon/"
const SHADER := preload("res://assets/shaders/building.gdshader")
const SHEET := 64.0  # pixels, on each side
const FLOOR := Vector2(0.0, 0.0)  # where the tiles are in the picture
const CARPET := Vector2(16.0, 0.0)
const WALL := Vector2(0.0, 16.0)
const HIGH_WALL := Vector2(16.0, 16.0)
const TOP := Vector2(32.0, 16.0)
const GATE := Vector2(0.0, 32.0)
const FRONT_HIGH := 3  # metres
const BACK_HIGH := 2
const TOOTH := 0.5  # metres; the battlements
const PAVED := 3  # rows before the gate
const CARPET_LONG := 2
const FRONT_LIGHT := Color(1.0, 1.0, 1.0)
const SIDE_LIGHT := Color(0.68, 0.68, 0.74)
const TOP_LIGHT := Color(0.86, 0.86, 0.9)
const CANDLES := 4  # pictures
const CANDLES_PER_SECOND := 7.0
const FLAG_SHADER := preload("res://assets/shaders/flag.gdshader")
const BANNER := Vector2(1.25, 1.95)  # metres
const BANNER_TOP := 2.85  # metres above the ground
const BANNER_PARTS := Vector2i(6, 14)  # it bends between these
const ROD := 0.14  # metres; how far the wood sticks out of the wall
const ROD_PART := 0.16  # of the picture

var _dungeon: Dungeon
var _stones := MeshInstance3D.new()
var _look := ShaderMaterial.new()
var _tool := SurfaceTool.new()
var _candles: SpriteBatch
var _banners := MeshInstance3D.new()
var _cloth := ShaderMaterial.new()
var _seconds: float = 0.0


func _init() -> void:
	_look.shader = SHADER
	_look.set_shader_parameter("picture", load(ART + "tiles.png"))
	_stones.material_override = _look
	_stones.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stones)
	var pictures: Dictionary = {}
	for number: int in CANDLES:
		pictures[StringName("candle_%d" % number)] = load(ART + "candle_%d.png" % number)
	_candles = SpriteBatch.new(SpriteSheet.new(pictures), 4)
	_candles.let_glow(0.8)
	add_child(_candles)
	_cloth.shader = FLAG_SHADER
	_cloth.set_shader_parameter("rod", ROD_PART)
	_banners.material_override = _cloth
	_banners.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_banners)
	hide()


func use(dungeon: Dungeon) -> void:
	_dungeon = dungeon
	visible = dungeon != null
	if dungeon == null:
		return
	_look.set_shader_parameter("tint", dungeon.look.tint)
	_look.set_shader_parameter("tint_part", dungeon.look.part)
	_build(dungeon.area)
	_cloth.set_shader_parameter("picture", load(ART + "banner_%d.png" % dungeon.look.banner))
	_hang_banners(dungeon.door().x, float(dungeon.area.end.y))


## Cloth in many small parts, so it can bend. The shader blows it about.
func _hang_banners(middle: float, wall: float) -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var part := Vector2.ONE / Vector2(BANNER_PARTS)
	for side: float in [-1.0, 1.0]:
		var left := middle + side * 2.5 - BANNER.x / 2.0
		for row: int in BANNER_PARTS.y:
			for column: int in BANNER_PARTS.x:
				var piece := Rect2(Vector2(column, row) * part, part)
				var from := Vector2(left, BANNER_TOP) + piece.position * Vector2(BANNER.x, -BANNER.y)
				var to := Vector2(left, BANNER_TOP) + piece.end * Vector2(BANNER.x, -BANNER.y)
				_quad([Vector3(from.x, from.y, wall + ROD), Vector3(to.x, from.y, wall + ROD),
					Vector3(to.x, to.y, wall + ROD), Vector3(from.x, to.y, wall + ROD)], piece, Color.WHITE, 1.0)
		# The top of the rod, back to the wall.
		_quad([Vector3(left, BANNER_TOP, wall), Vector3(left + BANNER.x, BANNER_TOP, wall),
			Vector3(left + BANNER.x, BANNER_TOP, wall + ROD), Vector3(left, BANNER_TOP, wall + ROD)],
			Rect2(0.0, 0.06, 1.0, 0.03), Color.WHITE, 1.0)
	_banners.mesh = _tool.commit()
	_banners.extra_cull_margin = 2.0


## Call it once a frame.
func show_dungeon(delta: float) -> void:
	if not visible:
		return
	_seconds += delta
	_candles.multimesh.visible_instance_count = 0
	var door := _dungeon.door()
	for number: int in 4:
		var side := -1.0 if number % 2 == 0 else 1.0
		var picture := StringName("candle_%d" % ((int(_seconds * CANDLES_PER_SECOND) + number * 3) % CANDLES))
		_candles.add(picture, Vector3(door.x + side * 1.55, 0.0, _dungeon.area.end.y + 0.35 + (number / 2) * 1.9))


func _build(area: Rect2i) -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left := float(area.position.x)
	var right := float(area.end.x)
	var back := float(area.position.y)
	var front := float(area.end.y)
	var gate := area.position.x + area.size.x / 2 - 1
	for column: int in range(area.position.x, area.end.x):
		var x := float(column)
		for row: int in range(area.position.y, area.end.y - 1):
			_flat(x, float(row), BACK_HIGH, TOP, TOP_LIGHT)
		for high: int in FRONT_HIGH:
			if (column == gate or column == gate + 1) and high < 2:
				_face(x, front, high, 1.0, GATE + Vector2((column - gate) * 16.0, (1 - high) * 16.0), FRONT_LIGHT)
			else:
				_face(x, front, high, 1.0, WALL if high == 0 else HIGH_WALL, FRONT_LIGHT)
		_face(x, front - 1.0, BACK_HIGH, FRONT_HIGH - BACK_HIGH, HIGH_WALL, SIDE_LIGHT)
		var is_tooth := (column - area.position.x) % 3 != 1 if column < gate + 1 else (area.end.x - 1 - column) % 3 != 1
		var top := float(FRONT_HIGH)
		if is_tooth:
			_face(x, front, FRONT_HIGH, TOOTH, HIGH_WALL, FRONT_LIGHT)
			top += TOOTH
		_flat(x, front - 1.0, top, TOP, TOP_LIGHT)
	for row: int in range(area.position.y, area.end.y):
		var most := FRONT_HIGH if row == area.end.y - 1 else BACK_HIGH
		for high: int in most:
			_side(left, float(row), high, HIGH_WALL if high > 0 else WALL)
			_side(right, float(row), high, HIGH_WALL if high > 0 else WALL)
	# The pavement gets ragged where the grass begins.
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(area)
	for row: int in PAVED:
		for column: int in range(area.position.x, area.end.x):
			var from_gate := absf(column + 0.5 - (gate + 1))
			if from_gate < 1.0 and row < CARPET_LONG:
				_flat(float(column), front + row, 0.02, CARPET + Vector2((column - gate) * 16.0, 0.0), FRONT_LIGHT)
			elif from_gate < 2.0 or luck.randf() > 0.2 + row * 0.25:
				_flat(float(column), front + row, 0.02, FLOOR, TOP_LIGHT)
	_stones.mesh = _tool.commit()
	_stones.custom_aabb = AABB(Vector3(left, 0.0, back), Vector3(right - left, 5.0, front + PAVED - back)).grow(2.0)


## A square of one metre that lies down.
func _flat(x: float, z: float, y: float, tile: Vector2, light: Color) -> void:
	_quad([Vector3(x, y, z), Vector3(x + 1.0, y, z), Vector3(x + 1.0, y, z + 1.0), Vector3(x, y, z + 1.0)],
		Rect2(tile, Vector2(16.0, 16.0)), light)


## One that stands and looks at the camera.
func _face(x: float, z: float, low: float, high: float, tile: Vector2, light: Color) -> void:
	_quad([Vector3(x, low + high, z), Vector3(x + 1.0, low + high, z), Vector3(x + 1.0, low, z), Vector3(x, low, z)],
		Rect2(tile, Vector2(16.0, 16.0 * high)), light)


func _side(x: float, z: float, low: float, tile: Vector2) -> void:
	_quad([Vector3(x, low + 1.0, z), Vector3(x, low + 1.0, z + 1.0), Vector3(x, low, z + 1.0), Vector3(x, low, z)],
		Rect2(tile, Vector2(16.0, 16.0)), SIDE_LIGHT)


func _quad(corners: Array[Vector3], part: Rect2, light: Color, sheet: float = SHEET) -> void:
	var points: Array[Vector2] = [part.position, Vector2(part.end.x, part.position.y), part.end,
		Vector2(part.position.x, part.end.y)]
	for corner: int in [0, 1, 2, 0, 2, 3]:
		_tool.set_color(light)
		_tool.set_uv(points[corner] / sheet)
		_tool.add_vertex(corners[corner])
