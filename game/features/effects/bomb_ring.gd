class_name BombRing
extends LightRing
## The ring of light of the golden garlic bomb. It is always exactly as far as the bomb itself.


func _init() -> void:
	super(Bomb.REACH)


func show_bomb(bomb: Bomb, between: float) -> void:
	visible = bomb != null
	if bomb == null:
		return
	position = Vector3(bomb.place.x, ABOVE_GROUND, bomb.place.y)
	var radius := bomb.radius + between * Bomb.SPEED * Horde.TICK
	_look.set_shader_parameter("radius", radius)
	_look.set_shader_parameter("strength", 1.0 - 0.6 * minf(1.0, radius / Bomb.REACH))


func _process(_delta: float) -> void:
	pass  # the bomb moves it
