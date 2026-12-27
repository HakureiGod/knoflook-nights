class_name SpriteBatch
extends MultiMeshInstance3D
## Many standing pictures from one sheet, drawn in one go.

const SPRITE_SHADER := preload("res://assets/shaders/sprite.gdshader")

const FAR := 50000.0  # metres; further than anyone walks in a night

var _sheet: SpriteSheet


## room: the most pictures this batch can ever show at once.
func _init(sheet: SpriteSheet, room: int) -> void:
	_sheet = sheet
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var look := ShaderMaterial.new()
	look.shader = SPRITE_SHADER
	look.set_shader_parameter("sheet", sheet.texture)
	quad.material = look
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = room
	multimesh.visible_instance_count = 0
	# The shader places the pictures, so Godot can't work out by itself where they are.
	custom_aabb = AABB(Vector3(-FAR, -10.0, -FAR), Vector3(FAR * 2.0, 20.0, FAR * 2.0))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Other pictures from now on, under the same names or not.
func use_sheet(sheet: SpriteSheet) -> void:
	_sheet = sheet
	((multimesh.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("sheet", sheet.texture)


## Draws these pictures over others that stand up to this many metres in front of them.
func bring_forward(metres: float) -> void:
	var look := (multimesh.mesh as QuadMesh).material as ShaderMaterial
	look.set_shader_parameter("forward", metres)


## These don't get a hole when they are in front of the hero, however high they are.
func never_hide() -> void:
	var look := (multimesh.mesh as QuadMesh).material as ShaderMaterial
	look.set_shader_parameter("can_hide", 0.0)


## A green wave that runs up over these pictures: 0 is at their feet, 1 is past their top. Below 0: none.
func show_heal_wave(part: float) -> void:
	var look := (multimesh.mesh as QuadMesh).material as ShaderMaterial
	look.set_shader_parameter("heal_wave", part)


## Lets these pictures keep part of their own colour in the dark: 0 is none, 1 is all of it.
func let_glow(part: float) -> void:
	var look := (multimesh.mesh as QuadMesh).material as ShaderMaterial
	look.set_shader_parameter("glow", part)


## Adds a picture and returns its number, for move() and show_picture().
func add(picture: StringName, foot: Vector3) -> int:
	var number := multimesh.visible_instance_count
	assert(number < multimesh.instance_count, "This batch is full")
	multimesh.visible_instance_count = number + 1
	move(number, foot)
	show_picture(number, picture)
	return number


func move(number: int, foot: Vector3) -> void:
	multimesh.set_instance_transform(number, Transform3D(Basis.IDENTITY, foot))


func show_picture(number: int, picture: StringName) -> void:
	multimesh.set_instance_custom_data(number, _sheet.shader_place(picture))


## Only the lower part of it, without this many rows of pixels at the top.
func show_lower_part(number: int, picture: StringName, without: int) -> void:
	var place := _sheet.shader_place(picture)
	place.g += without
	place.a = maxf(1.0, place.a - without)
	multimesh.set_instance_custom_data(number, place)


## The same picture, but white inside its outline.
func show_flash(number: int, picture: StringName) -> void:
	var place := _sheet.shader_place(picture)
	place.b += SpriteSheet.FLASH
	multimesh.set_instance_custom_data(number, place)
