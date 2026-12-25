class_name BurningView
extends SpriteBatch
## A small flame on everyone who burns, whichever weapon did it.

const MOST := 90


func _init() -> void:
	super(SpriteSheet.new(Weapon.flame_pictures()), MOST)
	let_glow(1.0)
	bring_forward(1.0)
	never_hide()


func show_burning(horde: Horde, between: float) -> void:
	multimesh.visible_instance_count = 0
	if horde == null or not horde.has_burning():
		return
	var now := Time.get_ticks_msec() / 1000.0
	for i: int in horde.count:
		if not horde.is_burning(i):
			continue
		if multimesh.visible_instance_count == MOST:
			return
		var x := lerpf(horde.old_x[i], horde.x[i], between)
		var z := lerpf(horde.old_z[i], horde.z[i], between)
		add(StringName("flame_%d" % (int(now * 9.0 + i * 1.7) % 3)), Vector3(x, 0.15, z))
