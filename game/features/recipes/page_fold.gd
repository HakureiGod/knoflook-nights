class_name PageFold
extends TextureRect
## Turns one page of the recipe book in real 3D, on a small screen of its own so it keeps big pixels. The page itself
## moves onto the sheet while it turns, and back to its book afterwards.

const PIXEL := 3.0  # one pixel of this is so many on the screen
const HEIGHT := 2400.0  # of the camera above the book
const PARTS := Vector2i(28, 14)  # the sheet bends between these
const SHADER := preload("res://features/recipes/page_fold.gdshader")

var _stage := SubViewport.new()
var _face := SubViewport.new()  # what is on the sheet
var _place := Control.new()
var _camera := Camera3D.new()
var _sheet := MeshInstance3D.new()
var _shadow := MeshInstance3D.new()
var _page: BookPage
var _book: Control  # where the page belongs


func _init(book: Control) -> void:
	_book = book
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stage.own_world_3d = true
	_stage.transparent_bg = true
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_stage)
	_face.transparent_bg = true
	_face.disable_3d = true
	_face.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_stage.add_child(_face)  # inside, so it's drawn first
	_face.add_child(_place)
	_camera.near = 100.0
	_camera.far = HEIGHT + 100.0
	_stage.add_child(_camera)
	for part: MeshInstance3D in [_shadow, _sheet]:
		var look := ShaderMaterial.new()
		look.shader = SHADER
		look.set_shader_parameter(&"is_shadow", part == _shadow)
		look.set_shader_parameter(&"paper", BookPage.PAPER)
		look.set_shader_parameter(&"shade", BookPage.PAPER_EDGE)
		part.material_override = look
		part.extra_cull_margin = 4000.0  # the shader moves it
		_stage.add_child(part)
	texture = _stage.get_texture()
	hide()


## part: how far it is, more than 0 and less than 1. lean: which corner goes first, -1 the top and 1 the bottom one.
func show_turning(page: BookPage, part: float, lean: float) -> void:
	if _page != page:
		stop()
		_begin(page)
	for one: MeshInstance3D in [_shadow, _sheet]:
		var look := one.material_override as ShaderMaterial
		look.set_shader_parameter(&"turn", part)
		look.set_shader_parameter(&"lean", lean)


## The page lies in the book again.
func stop() -> void:
	if _page == null:
		return
	_place.remove_child(_page)
	_book.add_child(_page)
	_book.move_child(_page, 0)
	_page = null
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_face.render_target_update_mode = SubViewport.UPDATE_DISABLED
	hide()


func _begin(page: BookPage) -> void:
	_page = page
	var room := (get_parent() as Control).size
	var margin := BookPage.PIXEL * 3.0  # the cover is that much larger
	var whole := _book.size + Vector2.ONE * margin * 2.0
	_stage.size = Vector2i((room / PIXEL).ceil())
	size = Vector2(_stage.size) * PIXEL
	_face.size = Vector2i(whole)
	_place.position = Vector2.ONE * margin
	_place.size = _book.size
	_camera.fov = rad_to_deg(2.0 * atan(size.y / 2.0 / HEIGHT))
	_camera.position = Vector3(size.x / 2.0, -size.y / 2.0, HEIGHT)
	var mesh := _make_mesh(whole)
	for one: MeshInstance3D in [_shadow, _sheet]:
		one.mesh = mesh
		one.position = Vector3(_book.position.x, margin - _book.position.y, 0.0)
		var look := one.material_override as ShaderMaterial
		look.set_shader_parameter(&"front", _face.get_texture())
		look.set_shader_parameter(&"sheet", whole)
		look.set_shader_parameter(&"margin", margin)
		look.set_shader_parameter(&"is_cover", page.recipe == null)
		look.set_shader_parameter(&"stiff", 0.8 if page.recipe == null else 0.0)
		look.set_shader_parameter(&"leather", BookPage.GOLD if Recipes.is_full() else BookPage.LEATHER)
	_book.remove_child(page)
	_place.add_child(page)
	page.modulate = Color.WHITE
	page.show()
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_face.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	show()


## Flat and divided into parts; its left top corner is in the middle of the world.
static func _make_mesh(whole: Vector2) -> ArrayMesh:
	var maker := SurfaceTool.new()
	maker.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in PARTS.y + 1:
		for column: int in PARTS.x + 1:
			var part := Vector2(column, row) / Vector2(PARTS)
			maker.set_uv(part)
			maker.add_vertex(Vector3(part.x * whole.x, -part.y * whole.y, 0.0))
	for row: int in PARTS.y:
		for column: int in PARTS.x:
			var first := row * (PARTS.x + 1) + column
			var below := first + PARTS.x + 1
			for corner: int in [first, first + 1, below, first + 1, below + 1, below]:
				maker.add_index(corner)
	return maker.commit()
