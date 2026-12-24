class_name Memory
extends RefCounted
## What the game remembers from one night to the next, kept on the phone. For now: who you have met.

const FILE := "user://memory.cfg"

static var file: String = FILE  # tests use another one
static var met: Array[StringName] = []  # their looks


static func _static_init() -> void:
	load_all()


static func load_all() -> void:
	met.clear()
	var saved := ConfigFile.new()
	if saved.load(file) != OK:
		return
	var looks: Variant = saved.get_value("people", "met", [])
	if looks is Array:
		for look: Variant in looks:
			met.append(StringName(str(look)))


static func remember(look: StringName) -> void:
	if look in met:
		return
	met.append(look)
	var saved := ConfigFile.new()
	saved.load(file)
	saved.set_value("people", "met", met.map(func(one: StringName) -> String: return String(one)))
	var problem := saved.save(file)
	if problem != OK:
		push_warning("The memory wasn't kept: %s" % error_string(problem))
