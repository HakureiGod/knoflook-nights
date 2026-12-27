class_name BossShow
extends TimedShow
## A boss arrives: it gets dark, two eyes light up, the ground shakes, and there it is with its name.
## A tap ends it.

const NAME_SIZE := 80  # smaller when it doesn't fit
const EYES := 0.35  # seconds, like the others
const RISE := 0.95
const NAME := 1.25
const END := 2.6
## How each one looks here: how much enlarged, its eyes (seen from its feet, in art pixels), and its light.
const LOOKS := {
	&"treant": {"zoom": 5.0, "eyes": Vector2(8.0, -53.0), "aside": -1.0, "size": Vector2(2.0, 2.0), "eye_colour": Color("ff7f27"),
		"light": Color(0.45, 0.75, 0.5, 0.14)},
	&"gravekeeper": {"zoom": 6.5, "eyes": Vector2(5.0, -69.0), "aside": 0.0, "size": Vector2(2.0, 2.0), "eye_colour": Color("2ce8f5"),
		"light": Color(0.15, 0.65, 1.0, 0.13)},
	&"giant_bat": {"zoom": 5.8, "eyes": Vector2(9.0, -39.0), "aside": 0.0, "size": Vector2(7.0, 4.0), "eye_colour": Color("ff3b30"),
		"light": Color(0.35, 0.75, 1.0, 0.14)},
	&"giant_toad": {"zoom": 6.0, "eyes": Vector2(18.0, -46.0), "aside": 0.0, "size": Vector2(9.0, 5.0), "eye_colour": Color("ffb030"),
		"light": Color(0.25, 0.9, 0.7, 0.13)},
	&"nightmare": {"zoom": 3.5, "eyes": Vector2(30.0, -108.5), "below": 42.0, "size": Vector2(6.0, 6.0), "eye_colour": Color("ff3b30"),
		"light": Color(0.6, 0.3, 1.0, 0.16)},
}

var _look: Dictionary
var _has_fog: bool = false
var _calm: Texture2D
var _angry: Texture2D
var _name := Label.new()
var _foggy := TextureRect.new()  # draws the picture instead, for one with fog


func _init(sounds: Sounds) -> void:
	super(sounds)
	_foggy.material = ShaderMaterial.new()
	(_foggy.material as ShaderMaterial).shader = preload("res://assets/shaders/foggy.gdshader")
	_foggy.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_foggy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_foggy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_foggy)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.add_theme_font_size_override("font_size", NAME_SIZE)
	_name.add_theme_color_override("font_color", Color("ff5a4a"))
	add_child(_name)


func begin(kind: EnemyKind) -> void:
	_look = LOOKS[kind.id]
	_calm = load(HordeView.ART + kind.pictures[0] + ".png")
	_angry = load(HordeView.ART + kind.ready_picture + ".png")
	_name.text = kind.name
	_has_fog = kind.has_fog
	_cues.clear()
	_add_cue(0.05, &"rumble", 1.0, 40)
	_add_cue(RISE, &"boss", 1.0, 120)
	_start()


func _end() -> float:
	return END


func _skip() -> void:
	_age = maxf(_age, END)


func _show_moment() -> void:
	_foggy.visible = _has_fog and _age >= RISE
	color = Color(0.02, 0.03, 0.05, 0.94 * minf(1.0, _age / 0.25))
	var shown := clampf((_age - NAME) / 0.15, 0.0, 1.0)
	_name.modulate.a = shown
	_name.size = Vector2(size.x, 120.0)
	_name.pivot_offset = _name.size / 2.0
	var wide := _name.get_theme_font("font").get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x
	_name.add_theme_font_size_override("font_size", mini(NAME_SIZE, int(NAME_SIZE * (size.x - 60.0) / wide)))
	_name.scale = Vector2.ONE * lerpf(2.2, 1.0, ease(shown, 0.4))
	_name.position = Vector2(0.0, size.y * 0.66)


func _draw_stage() -> void:
	var zoom: float = _look.zoom
	var foot := Vector2(size.x / 2.0, size.y * 0.62)
	if _age < RISE:
		# Only its eyes: the pixels round them stay black.
		if _age > EYES:
			var open := clampf((_age - EYES) / 0.2, 0.0, 1.0)
			for side: float in [-1.0, 1.0]:
				var eye := foot + Vector2(side * _look.eyes.x + _look.get("aside", -0.5), _look.eyes.y) * zoom
				var eye_size: Vector2 = _look.size * Vector2(1.0, open) * zoom
				_stage.draw_rect(Rect2(eye - eye_size / 2.0, eye_size), _look.eye_colour)
		return
	var since := _age - RISE
	var picture := _angry if since < 0.9 else _calm
	var drawn := picture.get_size() * zoom
	_draw_rays(foot - Vector2(0.0, drawn.y * 0.5), 1200.0 * minf(1.0, since / 0.3), _look.light)
	var shake := Vector2(sin(_age * 71.0), sin(_age * 53.0)) * 16.0 * maxf(0.0, 1.0 - since / 0.45) * Settings.shake_part()
	var pop := 1.0 + 0.2 * maxf(0.0, 1.0 - since / 0.2)
	var now := drawn * pop
	foot.y += _look.get("below", 0.0) * zoom
	var place := Rect2(foot + shake - Vector2(now.x / 2.0, now.y), now)
	if _has_fog:
		_foggy.texture = picture
		_foggy.position = place.position
		_foggy.size = place.size
	else:
		_stage.draw_texture_rect(picture, place, false)
	var flash := 1.0 - since / 0.2
	if flash > 0.0 and Settings.flashes:
		_stage.draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 1.0, 1.0, 0.7 * flash))
