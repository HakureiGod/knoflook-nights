class_name HuntView
extends SpriteBatch
## The friendly souls of the Grave Candle: small golden lights with a short tail.

const ART := "res://assets/art/effects/"
const TAIL := 3
const TAIL_STEP := 0.22  # metres
const HEIGHT := 0.55  # metres
const MOST := SoulHunt.MOST * (TAIL + 1)


func _init() -> void:
	super(SpriteSheet.new({&"head": load(ART + "wisp.png"), &"tail_0": load(ART + "wisp_tail_0.png"),
		&"tail_1": load(ART + "wisp_tail_1.png")}), MOST)
	let_glow(1.0)
	bring_forward(1.0)


func warm_up(place: Vector2) -> void:
	add(&"head", Vector3(place.x, 0.0, place.y))


func show_souls(souls: Array[SoulHunt.Soul], between: float) -> void:
	multimesh.visible_instance_count = 0
	for soul: SoulHunt.Soul in souls:
		if multimesh.visible_instance_count + TAIL + 1 > MOST:
			return
		var place := soul.old_place.lerp(soul.place, between)
		var height := HEIGHT * minf(1.0, soul.age / SoulHunt.RISES)
		if soul.goal >= 0:
			for number: int in range(TAIL, 0, -1):
				var at := place - soul.way * TAIL_STEP * number
				add(&"tail_0" if number == 1 else &"tail_1", Vector3(at.x, height + 0.12, at.y))
		elif soul.alone > SoulHunt.LOST - 0.6 and fmod(soul.alone, 0.2) < 0.1:
			continue  # it flickers before it goes out
		add(&"head", Vector3(place.x, height + sin(soul.age * 7.0) * 0.06, place.y))
