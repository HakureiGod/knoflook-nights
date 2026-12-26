class_name WadeMap
extends RefCounted
## Where the shallow water is, as a small picture of the ground round the hero: one pixel is one metre. Everything that
## stands there looks up in it that it's in the water up to its ankles (sprite.gdshader).

const SIZE := GlowMap.SIZE

var _image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_R8)
var _texture := ImageTexture.create_from_image(_image)


## One block of it.
static func of_block(map: GroundMap, area: Rect2i) -> Image:
	var shallows := Image.create_empty(area.size.x, area.size.y, false, Image.FORMAT_R8)
	for row: int in area.size.y:
		for column: int in area.size.x:
			if map.is_shallow(area.position.x + column, area.position.y + row):
				shallows.set_pixel(column, row, Color.RED)
	return shallows


## blocks: the corner of each, and its picture.
func draw(blocks: Dictionary[Vector2i, Image], hero: Vector2) -> void:
	var corner := Vector2i(hero.floor()) - Vector2i.ONE * (SIZE / 2)
	_image.fill(Color.BLACK)
	for at: Vector2i in blocks:
		_image.blit_rect(blocks[at], Rect2i(Vector2i.ZERO, blocks[at].get_size()), at - corner)
	_texture.update(_image)
	RenderingServer.global_shader_parameter_set("wade_map", _texture)
	RenderingServer.global_shader_parameter_set("wade_area", Vector4(corner.x, corner.y, SIZE, 1.0))


static func put_away() -> void:
	RenderingServer.global_shader_parameter_set("wade_area", Vector4(0.0, 0.0, 1.0, 0.0))
