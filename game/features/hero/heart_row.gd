class_name HeartRow
extends HBoxContainer
## The hero's hearts at the top of the screen: full ones and empty ones.

const ART := "res://assets/art/ui/"
const OUTLINE := Color("18142a")
const PIXEL := 6.0  # screen units per art pixel


static func picture(is_full: bool) -> Texture2D:
	return Outline.around(load(ART + ("heart_full.png" if is_full else "heart_empty.png")), OUTLINE)


func show_hearts(health: Health) -> void:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	for number: int in health.most:
		var heart := TextureRect.new()
		heart.texture = picture(number < health.left)
		heart.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.custom_minimum_size = heart.texture.get_size() * PIXEL
		heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(heart)
