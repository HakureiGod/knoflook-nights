class_name BallView
extends SpriteBatch
## Draws the ball in the village, with its shadow.

const PICTURES := 4
const PICTURE_EVERY := 0.28  # metres
const FAINT := 0.25  # metres above the ground; lower there is no shadow to see


func _init() -> void:
	var pictures: Dictionary = {&"shadow": load(VillageView.ART + "ball_shadow.png")}
	for number: int in PICTURES:
		pictures[StringName("ball_%d" % number)] = load(VillageView.ART + "ball_%d.png" % number)
	super(SpriteSheet.new(pictures), 2)
	let_glow(0.5)
	hide()


## ball: null when there is none here.
func show_ball(ball: Ball) -> void:
	visible = ball != null
	if ball == null:
		return
	multimesh.visible_instance_count = 0
	if ball.height > FAINT:
		add(&"shadow", Vector3(ball.place.x, 0.0, ball.place.y - 0.02))
	add(StringName("ball_%d" % (int(ball.rolled / PICTURE_EVERY) % PICTURES)), Vector3(ball.place.x, ball.height, ball.place.y))
