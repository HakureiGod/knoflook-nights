class_name Banners
extends MeshInstance3D
## Cloths that hang from a rod on a wall and move in the wind.

const ART := "res://assets/art/dungeon/"
const SHADER := preload("res://assets/shaders/flag.gdshader")
const SIZE := Vector2(1.25, 1.95)  # metres
const TOP := 2.85  # metres above the ground
const PARTS := Vector2i(6, 14)  # it bends between these
const ROD := 0.14  # metres; how far the wood sticks out of the wall
const ROD_PART := 0.16  # of the picture

var _cloth := ShaderMaterial.new()


## wind: 1 is outside, 0 is none.
func _init(wind: float) -> void:
	_cloth.shader = SHADER
	_cloth.set_shader_parameter("rod", ROD_PART)
	_cloth.set_shader_parameter("wind", wind)
	material_override = _cloth
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 2.0


## middles: the middle of each cloth, along the wall.
func hang(middles: PackedFloat32Array, wall: float, colour: int) -> void:
	_cloth.set_shader_parameter("picture", load(ART + "banner_%d.png" % colour))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var part := Vector2.ONE / Vector2(PARTS)
	for middle: float in middles:
		var left := middle - SIZE.x / 2.0
		for row: int in PARTS.y:
			for column: int in PARTS.x:
				var piece := Rect2(Vector2(column, row) * part, part)
				var from := Vector2(left, TOP) + piece.position * Vector2(SIZE.x, -SIZE.y)
				var to := Vector2(left, TOP) + piece.end * Vector2(SIZE.x, -SIZE.y)
				_add(tool, [Vector3(from.x, from.y, wall + ROD), Vector3(to.x, from.y, wall + ROD),
					Vector3(to.x, to.y, wall + ROD), Vector3(from.x, to.y, wall + ROD)], piece)
		# The top of the rod, back to the wall.
		_add(tool, [Vector3(left, TOP, wall), Vector3(left + SIZE.x, TOP, wall),
			Vector3(left + SIZE.x, TOP, wall + ROD), Vector3(left, TOP, wall + ROD)], Rect2(0.0, 0.06, 1.0, 0.03))
	mesh = tool.commit()


func _add(tool: SurfaceTool, corners: Array[Vector3], part: Rect2) -> void:
	var points: Array[Vector2] = [part.position, Vector2(part.end.x, part.position.y), part.end,
		Vector2(part.position.x, part.end.y)]
	for corner: int in [0, 1, 2, 0, 2, 3]:
		tool.set_uv(points[corner])
		tool.add_vertex(corners[corner])
