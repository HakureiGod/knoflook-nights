class_name Memory
extends RefCounted
## What the game remembers from one night to the next, kept on the phone: who you have met, your best night,
## the gold of all nights, and which hints you have had.

const FILE := "user://memory.cfg"
const REAL_NIGHT := 60.0  # seconds; a shorter one doesn't use up the gentle first night

static var file: String = FILE  # tests use another one
static var met: Array[StringName] = []  # their looks
static var hints: Array[StringName] = []
static var best: Night = null
static var is_new: bool = true  # nobody has played here for a whole minute yet
static var gold: int = 0  # nothing to spend it on between nights yet


static func _static_init() -> void:
	load_all()


static func load_all() -> void:
	met.clear()
	hints.clear()
	best = null
	gold = 0
	is_new = true
	var saved := ConfigFile.new()
	if saved.load(file) != OK:
		return
	_read_names(saved.get_value("people", "met", []), met)
	_read_names(saved.get_value("hints", "had", []), hints)
	gold = maxi(0, int(saved.get_value("nights", "gold", 0)))
	var night: Variant = saved.get_value("nights", "best", {})  # a save without one is fine
	if night is Dictionary and not night.is_empty():
		best = Night.from(night)
	is_new = bool(saved.get_value("nights", "is_new", best == null or best.seconds < REAL_NIGHT))


static func remember(look: StringName) -> void:
	if look in met:
		return
	met.append(look)
	_keep("people", "met", _as_text(met))


static func add_gold(found: int) -> void:
	if found <= 0:
		return
	gold += found
	_keep("nights", "gold", gold)


## Keeps the night if it's the best so far, and returns whether it was.
static func remember_night(night: Night) -> bool:
	if is_new and night.seconds >= REAL_NIGHT:
		is_new = false
		_keep("nights", "is_new", false)
	if not night.beats(best):
		return false
	best = night
	_keep("nights", "best", night.to_dictionary())
	return true


static func remember_hint(hint: StringName) -> void:
	if hint in hints:
		return
	hints.append(hint)
	_keep("hints", "had", _as_text(hints))


## As if the game was never played: the hints and the gentle first night come back. The best night stays.
static func start_afresh() -> void:
	is_new = true
	_keep("nights", "is_new", true)
	hints.clear()
	_keep("hints", "had", [])


static func _read_names(saved: Variant, names: Array[StringName]) -> void:
	if saved is Array:
		for one: Variant in saved:
			names.append(StringName(str(one)))


static func _as_text(names: Array[StringName]) -> Array:
	return names.map(func(one: StringName) -> String: return String(one))


static func _keep(section: String, key: String, value: Variant) -> void:
	var saved := ConfigFile.new()
	saved.load(file)
	saved.set_value(section, key, value)
	var problem := saved.save(file)
	if problem != OK:
		push_warning("The memory wasn't kept: %s" % error_string(problem))
