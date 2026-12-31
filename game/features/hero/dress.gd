class_name Dress
extends RefCounted
## Paints somebody in another colour and puts a hat on them. The hats are pictures of their own in assets/art/hats,
## looking to the left; the middle of their bottom row goes to the "hat" place in data/looks.json. Who has something on
## their head already takes it off first: "bare" are the shades of the plain garlic, "bare_picture"
## is a picture without it, "cut" the rows of a helmet.

const HATS := "res://assets/art/hats/"
const STONE: Array[Color] = [Color("4e485c"), Color("7d7688"), Color("9d96a8"), Color("bcb5c8"), Color("d8d2e2")]  # from dark to light
const GOLD: Array[Color] = [Color("7a4a14"), Color("b8862a"), Color("e0b03a"), Color("ffd23a"), Color("fff0a0")]
const PLAIN := "heroes/garlic_blue_left"

static var _made: Dictionary[String, Texture2D] = {}


static func hat_picture(id: StringName) -> Texture2D:
	return load(HATS + id + ".png")


## frame: which of their pictures, "" for the usual one. Without an outfit: in what they wear now.
static func picture(one: Characters.Character, frame: String = "", outfit: Wardrobe.Outfit = null) -> Texture2D:
	if outfit == null:
		outfit = Wardrobe.worn_by(one)
	if outfit.hat == &"" and outfit.colour == &"":
		return load(ShopScreen.ART + one.picture + frame + ".png")
	var key := "%s%s/%s/%s" % [one.id, frame, outfit.hat, outfit.colour]
	if not _made.has(key):
		_made[key] = ImageTexture.create_from_image(_draw(one, frame, outfit))
	return _made[key]


## A statue of them, with a golden hat.
static func stone(one: Characters.Character, outfit: Wardrobe.Outfit) -> Texture2D:
	return ImageTexture.create_from_image(_draw(one, "/still_left_0" if one.id == &"nora" else "", outfit, true))


## In these shades instead of its own, as dark or as light as they were.
static func _carve(image: Image, shades: Array[Color]) -> void:
	for y: int in image.get_height():
		for x: int in image.get_width():
			var now := image.get_pixel(x, y)
			if now.a > 0.0:
				image.set_pixel(x, y, Color(shades[mini(int(now.get_luminance() * shades.size()), shades.size() - 1)], now.a))


static func _draw(one: Characters.Character, frame: String, outfit: Wardrobe.Outfit, is_stone: bool = false) -> Image:
	var how: Dictionary = Wardrobe.people[String(one.id)]
	var is_bare: bool = outfit.hat != &"" and not how.get("bare", {}).is_empty()
	var drawn: String = PLAIN if is_bare else how.bare_picture if outfit.hat != &"" and how.has("bare_picture") else one.picture + frame
	var image := (load(ShopScreen.ART + drawn + ".png") as Texture2D).get_image()
	image.convert(Image.FORMAT_RGBA8)
	if is_bare:
		_repaint(image, _colours(how.bare.keys()), _colours(how.bare.values()))
	if outfit.colour != &"":
		_repaint(image, _colours(how.shades), Wardrobe.colour(one, outfit.colour).to)
	if is_stone:
		image = image.duplicate()
		_carve(image, STONE)
	if outfit.hat == &"":
		return image
	var hat: Image = hat_picture(outfit.hat).get_image().duplicate()
	if is_stone:
		hat.convert(Image.FORMAT_RGBA8)
		_carve(hat, GOLD)
	return _put_on(image, hat, how, frame)


static func _put_on(image: Image, hat: Image, how: Dictionary, frame: String) -> Image:
	hat.convert(Image.FORMAT_RGBA8)
	var pose := frame.trim_prefix("/").rstrip("0123456789").trim_suffix("_")
	if pose.ends_with("right"):
		hat.flip_x()
	var at: Array = how.hat[pose] if how.hat.has(pose) else how.hat[""]
	var head := Vector2i(int(at[0]), int(at[1]) + image.get_used_rect().position.y)  # it nods while running
	if how.has("cut"):
		image.fill_rect(Rect2i(0, 0, image.get_width(), int(how.cut)), Color.TRANSPARENT)
	var corner := Vector2i(head.x - hat.get_width() / 2, head.y - hat.get_height())
	var above := maxi(0, -corner.y)
	var beside := maxi(0, maxi(-corner.x, corner.x + hat.get_width() - image.get_width()))  # equal, so the feet stay in the middle
	var whole := Image.create_empty(image.get_width() + beside * 2, image.get_height() + above, false, Image.FORMAT_RGBA8)
	whole.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(beside, above))
	whole.blend_rect(hat, Rect2i(Vector2i.ZERO, hat.get_size()), corner + Vector2i(beside, above))
	return whole


static func _colours(shades: Array) -> Array[Color]:
	var all: Array[Color] = []
	for shade: String in shades:
		all.append(Color(shade))
	return all


static func _repaint(image: Image, from: Array[Color], to: Array[Color]) -> void:
	var swaps: Dictionary[int, Color] = {}
	for number: int in from.size():
		swaps[from[number].to_rgba32()] = to[number]
	for y: int in image.get_height():
		for x: int in image.get_width():
			var now := image.get_pixel(x, y).to_rgba32()
			if swaps.has(now):
				image.set_pixel(x, y, swaps[now])
