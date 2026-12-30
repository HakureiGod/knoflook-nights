class_name LanceWeapon
extends StabbingWeapon
## The Dragon Lance: a stab with fire at the point. Everyone it hits burns for kind.burn_seconds.

const FLAMES_PER_SECOND := 14.0

var _flames: Array[Texture2D] = []


func _init() -> void:
	super()
	wood = Color("a02838")
	wood_lit = Color("f0604c")
	steel = Color("ffc848")
	for number: int in 3:
		_flames.append(load(ART + "flame_%d.png" % number))


func _stab(horde: Horde, hero: Vector2, to: Vector2) -> void:
	horde.ignite_line(hero, to, kind)  # first, or the pushed ones are out of reach
	super(horde, hero, to)
	struck.emit(&"fire")


func _draw_point(tip: Vector2, along: Vector2) -> void:
	var picture := int(Time.get_ticks_msec() / 1000.0 * FLAMES_PER_SECOND)
	for number: int in 3:
		var flame := _flames[(picture + number) % _flames.size()]
		var foot := (tip + along * (2.0 - number * 7.0)).round()
		_drawing.draw_texture(flame, foot - Vector2(floorf(flame.get_width() / 2.0), flame.get_height() - 3.0))
