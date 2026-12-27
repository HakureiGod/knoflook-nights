class_name Figure
extends Control
## A character: in its colours when you have it, and otherwise a dark shape with a question mark.

const SHAPE := preload("res://features/goals/shape.gdshader")
const DARK := Color("3b4a63")

var _shape := ShaderMaterial.new()
var _mark: Label
var _picture: TextureRect
var _who: Characters.Character


func _init(character: StringName, room: Vector2, is_known: bool) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = room
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_who = Characters.find(character)
	_picture = ShopScreen.make_picture(_who.picture, room)
	var picture := _picture
	dress()
	_shape.shader = SHAPE
	_shape.set_shader_parameter(&"dark", DARK)
	picture.material = _shape
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(picture)
	_mark = LevelCard.make_line("?", roundi(room.y * 0.6), Color.WHITE)
	_mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mark)
	light_up(1.0 if is_known else 0.0)


## In what they wear, or in something they try on.
func dress(outfit: Wardrobe.Outfit = Wardrobe.worn_by(_who)) -> void:
	_picture.texture = Dress.picture(_who, "", outfit)


## part: 0 only its shape, 1 all its colours.
func light_up(part: float) -> void:
	_shape.set_shader_parameter(&"light", part)
	_mark.modulate.a = 1.0 - minf(1.0, part * 3.0)
