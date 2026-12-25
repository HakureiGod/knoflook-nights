class_name DawnShow
extends TimedShow
## The Nightmare is beaten: the sun rises behind the hero. A tap skips it.

const SUN := 0.2  # seconds, like the others
const TITLE := 1.1
const LINE := 1.6
const END := 4.2
const ZOOM := 9.0
const NIGHT := Color("4a1a38")
const MORNING := Color("f29a55")

var _title := Label.new()
var _line := Label.new()


func _init(sounds: Sounds) -> void:
	super(sounds)
	for label: Label in [_title, _line]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
	_title.text = "Dawn!"
	_title.add_theme_font_size_override("font_size", 144)
	_title.add_theme_color_override("font_color", Color("fff0a8"))
	_line.text = "You survived the night"
	_line.add_theme_font_size_override("font_size", 38)


func begin() -> void:
	_cues.clear()
	_add_cue(SUN, &"dawn", 1.0, 60)
	_add_cue(TITLE, &"power", 1.0, 40)
	_start()


func _end() -> float:
	return END


func _skip() -> void:
	_age = maxf(_age, END)


func _show_moment() -> void:
	var risen := smoothstep(0.0, 1.8, _age)
	color = Color(NIGHT.lerp(MORNING, risen), minf(1.0, _age / 0.3))
	var shown := clampf((_age - TITLE) / 0.18, 0.0, 1.0)
	_title.modulate.a = shown
	_title.size = Vector2(size.x, 170.0)
	_title.pivot_offset = _title.size / 2.0
	_title.scale = Vector2.ONE * lerpf(1.8, 1.0, ease(shown, 0.4))
	_title.position = Vector2(0.0, size.y * 0.17)
	_line.modulate.a = clampf((_age - LINE) / 0.25, 0.0, 1.0)
	_line.size = Vector2(size.x, 60.0)
	_line.position = Vector2(0.0, size.y * 0.17 + 175.0)


func _draw_stage() -> void:
	var ground := size.y * 0.66
	var risen := 1.0 - pow(1.0 - clampf((_age - SUN) / 1.6, 0.0, 1.0), 3.0)
	var sun := Vector2(size.x / 2.0, ground + 170.0 - 330.0 * risen)
	_draw_rays(sun, 1500.0 * risen, Color(1.0, 0.93, 0.6, 0.22))
	for ring: int in 3:
		_stage.draw_circle(sun, 230.0 - ring * 32.0, [Color(1.0, 0.8, 0.4, 0.35), Color("ffd66b"), Color("fff0a8")][ring])
	_stage.draw_rect(Rect2(0.0, ground, size.x, size.y - ground), Color("2b1a35").lerp(Color("4f6b3a"), risen))
	_stage.draw_rect(Rect2(0.0, ground, size.x, ZOOM), Color("5a2a45").lerp(Color("a8c060"), risen))
	var hop := absf(sin((_age - TITLE) * 7.0)) * 46.0 * float(_age > TITLE)
	var hero: Texture2D = load(ShopScreen.ART + Characters.current().picture + ".png")
	var drawn := hero.get_size() * ZOOM
	_stage.draw_texture_rect(hero, Rect2(Vector2(size.x / 2.0 - drawn.x / 2.0, ground + ZOOM * 2.0 - drawn.y - hop), drawn), false)
