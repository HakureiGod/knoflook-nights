class_name FloorBatch
extends MultiMeshInstance3D
## Many pictures that lie flat on the ground, drawn in one go. Write them anew every frame: clear(), then lay().

const LOOK := preload("res://assets/shaders/flat.gdshader")
const PIXELS_PER_METRE := 16.0

var _sheet: SpriteSheet


## room: the most pictures at once. order: higher ones lie on top.
func _init(sheet: SpriteSheet, room: int, order: int = 0) -> void:
	_sheet = sheet
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	var look := ShaderMaterial.new()
	look.shader = LOOK
	look.render_priority = order
	look.set_shader_parameter("sheet", sheet.texture)
	plane.material = look
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = plane
	multimesh.instance_count = room
	multimesh.visible_instance_count = 0
	custom_aabb = AABB(Vector3(-SpriteBatch.FAR, -1.0, -SpriteBatch.FAR), Vector3(SpriteBatch.FAR * 2.0, 2.0, SpriteBatch.FAR * 2.0))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func clear() -> void:
	multimesh.visible_instance_count = 0


## turn: a quarter turn makes what goes from left to right go down. shines: 0 is as dark as the ground, 1 is its own colour.
func lay(picture: StringName, place: Vector2, height: float, shines: float = 0.0, strength: float = 1.0, turn: float = 0.0) -> void:
	var number := multimesh.visible_instance_count
	if number == multimesh.instance_count:
		return
	multimesh.visible_instance_count = number + 1
	var part := _sheet.shader_place(picture)
	var size := Vector3(part.b / PIXELS_PER_METRE, 1.0, part.a / PIXELS_PER_METRE)
	multimesh.set_instance_transform(number, Transform3D(Basis(Vector3.UP, -turn) * Basis.from_scale(size), Vector3(place.x, height, place.y)))
	multimesh.set_instance_color(number, Color(shines, 0.0, 0.0, strength))
	multimesh.set_instance_custom_data(number, part)
