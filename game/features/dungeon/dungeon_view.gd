class_name DungeonView
extends Node3D
## Draws the old building: walls of stone blocks with a gate, a carpet that comes out, candles and two banners.
## The tiles are those of the Dungeon in Knoflook Idle.

const ART := "res://assets/art/dungeon/"
const SHADER := preload("res://assets/shaders/building.gdshader")
const GATE_SHADER := preload("res://assets/shaders/gate.gdshader")
const FRONT_HIGH := 3  # metres
const BACK_HIGH := 2
const TOOTH := 0.5  # metres; the battlements
const PAVED := 3  # rows before the gate
const CARPET_LONG := 2
const GATE_HIGH := 2.0

var _dungeon: Dungeon
var _stones := MeshInstance3D.new()
var _look := ShaderMaterial.new()
var _gate := MeshInstance3D.new()
var _bars := ShaderMaterial.new()
var _candles := Candles.new(4)
var _banners := Banners.new(1.0)


func _init() -> void:
	_look.shader = SHADER
	_look.set_shader_parameter("picture", load(ART + "tiles.png"))
	_stones.material_override = _look
	_bars.shader = GATE_SHADER
	_bars.set_shader_parameter("picture", load(ART + "gate.png"))
	var door := QuadMesh.new()
	door.size = Vector2(DungeonRoom.DOOR_WIDE, GATE_HIGH)
	_gate.mesh = door
	_gate.material_override = _bars
	for part: GeometryInstance3D in [_stones, _gate, _candles, _banners]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
	hide()


func use(dungeon: Dungeon) -> void:
	_dungeon = dungeon
	visible = dungeon != null
	if dungeon == null:
		return
	_look.set_shader_parameter("tint", dungeon.look.tint)
	_look.set_shader_parameter("tint_part", dungeon.look.part)
	_build(dungeon.area)
	var middle := dungeon.door().x
	var front := float(dungeon.area.end.y)
	_gate.position = Vector3(middle, GATE_HIGH / 2.0, front + 0.02)
	_banners.hang(PackedFloat32Array([middle - 2.5, middle + 2.5]), front, dungeon.look.banner)
	var places := PackedVector2Array()
	for number: int in 4:
		places.append(Vector2(middle + (-1.55 if number % 2 == 0 else 1.55), front + 0.35 + (number / 2) * 1.9))
	_candles.put(places)


## Call it once a frame.
func show_dungeon(delta: float) -> void:
	if not visible:
		return
	_bars.set_shader_parameter("risen", _dungeon.gate)
	_candles.flicker(delta)


func _build(area: Rect2i) -> void:
	var stone := StoneMesh.new()
	var left := float(area.position.x)
	var right := float(area.end.x)
	var back := float(area.position.y)
	var front := float(area.end.y)
	var gate := area.position.x + area.size.x / 2 - 1
	for column: int in range(area.position.x, area.end.x):
		var x := float(column)
		for row: int in range(area.position.y, area.end.y - 1):
			stone.flat(x, float(row), BACK_HIGH, StoneMesh.TOP, StoneMesh.TOP_LIGHT)
		for high: int in FRONT_HIGH:
			if (column == gate or column == gate + 1) and high < 2:
				stone.face(x, front, high, 1.0, StoneMesh.ARCH + Vector2((column - gate) * 16.0, (1 - high) * 16.0),
					StoneMesh.FRONT_LIGHT)
			else:
				stone.face(x, front, high, 1.0, StoneMesh.WALL if high == 0 else StoneMesh.HIGH_WALL, StoneMesh.FRONT_LIGHT)
		stone.face(x, front - 1.0, BACK_HIGH, FRONT_HIGH - BACK_HIGH, StoneMesh.HIGH_WALL, StoneMesh.SIDE_LIGHT)
		var is_tooth := (column - area.position.x) % 3 != 1 if column < gate + 1 else (area.end.x - 1 - column) % 3 != 1
		var top := float(FRONT_HIGH)
		if is_tooth:
			stone.face(x, front, FRONT_HIGH, TOOTH, StoneMesh.HIGH_WALL, StoneMesh.FRONT_LIGHT)
			top += TOOTH
		stone.flat(x, front - 1.0, top, StoneMesh.TOP, StoneMesh.TOP_LIGHT)
	for row: int in range(area.position.y, area.end.y):
		var most := FRONT_HIGH if row == area.end.y - 1 else BACK_HIGH
		for high: int in most:
			for x: float in [left, right]:
				stone.side(x, float(row), high, 1.0, StoneMesh.HIGH_WALL if high > 0 else StoneMesh.WALL)
	# The pavement gets ragged where the grass begins.
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(area)
	for row: int in PAVED:
		for column: int in range(area.position.x, area.end.x):
			var from_gate := absf(column + 0.5 - (gate + 1))
			if from_gate < 1.0 and row < CARPET_LONG:
				stone.flat(float(column), front + row, StoneMesh.CARPET_HIGH, StoneMesh.CARPET + Vector2((column - gate) * 16.0, 0.0),
					StoneMesh.FRONT_LIGHT)
			elif from_gate < 2.0 or luck.randf() > 0.2 + row * 0.25:
				stone.flat(float(column), front + row, StoneMesh.CARPET_HIGH, StoneMesh.FLOOR, StoneMesh.TOP_LIGHT)
	_stones.mesh = stone.finish()
	_stones.custom_aabb = AABB(Vector3(left, 0.0, back), Vector3(right - left, 5.0, front + PAVED - back)).grow(2.0)
