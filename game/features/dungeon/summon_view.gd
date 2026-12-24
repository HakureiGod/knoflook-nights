class_name SummonView
extends MultiMeshInstance3D
## Circles on the floor where enemies are about to come up.

const MOST := 40
const WIDE := 1.5  # metres
const ABOVE_GROUND := 0.025


func _init() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * WIDE
	var look := ShaderMaterial.new()
	look.shader = preload("res://assets/shaders/summon.gdshader")
	plane.material = look
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = plane
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	custom_aabb = AABB(Vector3(-SpriteBatch.FAR, -1.0, -SpriteBatch.FAR), Vector3(SpriteBatch.FAR * 2.0, 2.0, SpriteBatch.FAR * 2.0))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func show_coming(coming: Array[DungeonFight.Coming]) -> void:
	var shown := mini(coming.size(), MOST)
	multimesh.visible_instance_count = shown
	for number: int in shown:
		put(number, coming[number].place, 1.0 - coming[number].left / DungeonFight.WARNING)


func put(number: int, place: Vector2, part: float) -> void:
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, number + 1)
	multimesh.set_instance_transform(number, Transform3D(Basis.IDENTITY, Vector3(place.x, ABOVE_GROUND, place.y)))
	multimesh.set_instance_custom_data(number, Color(part, 0.0, 0.0, 0.0))
