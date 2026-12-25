class_name MineGate
extends MeshInstance3D
## The mountain with the way into the Old Mine, north of the fire in Greenwood. It's only there while the camera flies to
## it: in a night the forest has no end.

const AWAY := 47.0  # metres north of the fire
const ASIDE := 0.85  # as far to the side as the camera looks at the fire
const HALF := 26  # metres to both sides
const HIGH := 16  # metres
const DOOR := Rect2i(-3, 0, 6, 6)
const DEEP := 5.0
## From its usual place, the camera flies this far. Then it's so close to the dark in the door that you see nothing else.
const INSIDE := Vector3(0.0, -16.8, -62.6)
const WOOD := Vector2(48.0, 16.0)
const WOOD_SIZE := Vector2(16.0, 16.0)
const NIGHT := Color(0.0, 0.0, 0.0)


func _init() -> void:
	var stone := StoneMesh.new()
	var luck := RandomNumberGenerator.new()
	luck.seed = 4
	var step := 0
	for x: int in range(-HALF, HALF):
		if posmod(x, 3) == 0:
			step = luck.randi_range(0, 2)
		var out := 0.0 if absi(x) < 6 else float(step)  # parts of the rock stand forward
		for y: int in range(0, HIGH + 10, 2):
			if DOOR.has_point(Vector2i(x, y)):
				continue
			var back := -float(maxi(0, y - 8)) * 0.8  # it leans back, higher up
			stone.face_part(Rect2(x, y, 1.0, 2.0), out + back, Rect2(posmod(x + y, 3) * 16.0, 3.0, 16.0, 26.0),
				Color.WHITE if y < 10 else Color(0.8, 0.8, 0.86))
			if out > 0.0:
				for side: float in [0.0, 1.0]:
					stone.side_part(x + side, Rect2(back, y, out, 2.0), Rect2(0.0, 0.0, 16.0, 32.0), StoneMesh.SIDE_LIGHT)
	var left := float(DOOR.position.x)
	var right := float(DOOR.end.x)
	var top := float(DOOR.end.y)
	stone.face_part(Rect2(left, 0.0, right - left, top), -0.6, Rect2(64.0, 0.0, 16.0, 16.0), NIGHT)
	for x: float in [left, right - 0.8]:  # posts, and a beam on them
		for y: int in int(top):
			stone.face_part(Rect2(x, y, 0.8, 1.0), 0.15, Rect2(WOOD, WOOD_SIZE), Color.WHITE)
	for x: int in range(int(left) - 1, int(right) + 1):
		stone.face_part(Rect2(x, top - 0.6, 1.0, 1.0), 0.25, Rect2(WOOD, WOOD_SIZE), Color.WHITE)
	mesh = stone.finish()
	material_override = RockMesh.rock_look()
	hide()


func stand(start: Vector2) -> void:
	position = Vector3(start.x + ASIDE, 0.0, start.y - AWAY)
