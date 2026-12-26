class_name GlowMap
extends RefCounted
## The light of the lamps and crystals in a mine and the mushrooms of a marsh, as a small picture of the ground round the hero: one pixel is one
## metre. Everything that is drawn looks up its own light in it (night.gdshaderinc).

const SIZE := 112  # metres, on each side
const REACH := 6  # metres
const LAMP := Color(1.0, 0.74, 0.42)
const COLOURS: Dictionary[StringName, Color] = {
	&"mine_lamp": LAMP,
	&"mine_crystal_blue": Color(0.3, 0.62, 0.95),
	&"mine_crystal_pink": Color(0.78, 0.42, 0.86),
	&"marsh_mushroom_green": Color(0.45, 0.85, 0.4),
	&"marsh_mushroom_purple": Color(0.72, 0.42, 0.9),
}
const STRENGTH: Dictionary[StringName, float] = {&"mine_lamp": 0.95, &"mine_crystal_blue": 0.75, &"mine_crystal_pink": 0.7,
	&"marsh_mushroom_green": 0.75, &"marsh_mushroom_purple": 0.75}

static var _spots: Dictionary[StringName, Image] = {}

var _image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
var _texture := ImageTexture.create_from_image(_image)


static func shines(picture: StringName) -> bool:
	return COLOURS.has(picture)


## lights: {picture, foot}, like the things of the map.
func draw(lights: Array[Dictionary], hero: Vector2) -> void:
	var corner := Vector2i(hero.floor()) - Vector2i.ONE * (SIZE / 2)
	_image.fill(Color.BLACK)
	for light: Dictionary in lights:
		var at := Vector2i(floori(light.foot.x), floori(light.foot.z)) - corner - Vector2i.ONE * REACH
		_image.blend_rect(_spot(light.picture), Rect2i(0, 0, REACH * 2 + 1, REACH * 2 + 1), at)
	_texture.update(_image)
	RenderingServer.global_shader_parameter_set("glow_map", _texture)
	RenderingServer.global_shader_parameter_set("glow_area", Vector4(corner.x, corner.y, SIZE, 1.0))


static func put_out() -> void:
	RenderingServer.global_shader_parameter_set("glow_area", Vector4(0.0, 0.0, 1.0, 0.0))


static func _spot(picture: StringName) -> Image:
	if not _spots.has(picture):
		var spot := Image.create_empty(REACH * 2 + 1, REACH * 2 + 1, false, Image.FORMAT_RGBA8)
		for y: int in REACH * 2 + 1:
			for x: int in REACH * 2 + 1:
				var away := Vector2(x - REACH, y - REACH).length() / REACH
				spot.set_pixel(x, y, Color(COLOURS[picture], pow(maxf(0.0, 1.0 - away), 1.3) * STRENGTH[picture]))
		_spots[picture] = spot
	return _spots[picture]
