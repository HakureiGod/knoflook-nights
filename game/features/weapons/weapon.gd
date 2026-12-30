class_name Weapon
extends Node3D
## One way to attack. Its numbers come from data/weapons.json, and get better with every level.

const ART := "res://assets/art/weapons/"

const AGAIN_SECONDS := 0.3  # until the second time

## It did something you should hear.
signal struck(sound: StringName)

## It gives the hero this much health back.
signal healed(health: int)

var kind: WeaponKind

var _is_second: bool = false


## The weapon's numbers, after every level.
func use(new_kind: WeaponKind) -> void:
	kind = new_kind


## Call once every horde tick.
func tick(_horde: Horde, _hero: Vector2) -> void:
	pass


## The seconds until the next attack. Call it once for every attack: with luck it comes at once, but never a third time.
func pause() -> float:
	_is_second = not _is_second and kind.again_chance > 0.0 and randf() < kind.again_chance
	return minf(AGAIN_SECONDS, kind.seconds) if _is_second else kind.seconds


## Call once a frame. between: how far we are from the last tick (0) to the next (1).
func show_weapon(_foot: Vector3, _between: float) -> void:
	pass


## A hit is about to land. Returns whether this weapon stops it.
func block() -> bool:
	return false


## The enemies nearest to the hero and in reach, nearest first. Things that break come after all of them.
func nearest(horde: Horde, hero: Vector2, wanted: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	for number: int in wanted:
		var closest := -1
		var least := kind.reach * kind.reach
		var least_thing := least
		var thing := -1
		for i: int in horde.count:
			var away_x := horde.x[i] - hero.x
			var away_z := horde.z[i] - hero.y
			var squared := away_x * away_x + away_z * away_z
			if squared >= least or i in found:
				continue
			if horde.standing > 0 and horde.stands(i):
				if squared < least_thing:
					least_thing = squared
					thing = i
				continue
			least = squared
			closest = i
		if closest < 0:
			closest = thing
		if closest < 0:
			break
		found.append(closest)
	return found


## One of the weapon's pictures (extra is added to its file name) in four directions, as name to texture.
## Quarter turns keep every pixel square.
func turned_pictures(extra: String) -> Dictionary:
	var pictures: Dictionary = {}
	var image := (load(ART + kind.id + extra + ".png") as Texture2D).get_image()
	image.convert(Image.FORMAT_RGBA8)
	for quarter: int in 4:
		pictures[picture_name(extra, quarter)] = ImageTexture.create_from_image(image)
		image.rotate_90(CLOCKWISE)
	return pictures


## The picture that points this way, out of eight: extra is one that points right, diagonal one that points
## right and down.
func picture_towards(angle: float, extra: String = "", diagonal: String = "_diagonal") -> StringName:
	var eighth := posmod(roundi(angle / TAU * 8.0), 8)
	return picture_name(extra if eighth % 2 == 0 else diagonal, eighth / 2)


## Where to put a square picture (its side in pixels), so that its middle is this high above the place. Its foot
## stays on the ground, nearer to the camera: below the ground it would be cut off.
static func middle_at(place: Vector2, height: float, side: float) -> Vector3:
	var below := side / 2.0 / FieldCamera.PIXELS_PER_METRE - height * cos(FieldCamera.TILT)
	return Vector3(place.x, 0.0, place.y + below / sin(FieldCamera.TILT))


## Three big flames and three small ones.
static func flame_pictures() -> Dictionary:
	var pictures: Dictionary = {}
	for number: int in 3:
		for form: String in ["flame_%d", "flame_low_%d"]:
			pictures[StringName(form % number)] = load(ART + form % number + ".png")
	return pictures


func picture_name(extra: String, quarter: int) -> StringName:
	return StringName("%s%s_%d" % [kind.id, extra, quarter])
