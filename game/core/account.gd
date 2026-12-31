class_name Account
extends RefCounted
## Who you are online: a name, and a secret key that only this phone has. The server knows the same player by that
## key. It has a file of its own, because a name that has to leave the server must also be remembered after the save
## is deleted.
##
## Who signs in with Google has the same player on every phone, each with a key of its own.
##
## The phone always goes first. What the server hasn't heard yet waits here until there is internet.

const FILE := "user://online.cfg"
const NEW := ".new"
const SHORTEST := 3
const LONGEST := 14
const KEY_BYTES := 32
const MOST_HIDDEN := 200

static var file: String = FILE  # tests use another one
static var is_on: bool = true  # tests turn it off: nobody is asked, and nothing is sent
static var name: String = ""
static var sent: String = ""  # the name the server has
static var key: String = ""
static var gone: Array[String] = []  # keys of players the server still has to forget
static var scores: Array[Dictionary] = []  # those the server hasn't heard yet: see Ranks
static var has_old: bool = true  # what you did before you had a name still has to be added to those
static var has_old_nights: bool = true  # the same, for the lists of the places
static var was_asked: bool = false
static var was_refused: bool = false  # the server didn't allow the name
static var has_google: bool = false  # signed in with Google
static var hidden: Array[String] = []  # players you don't want to see in the village
static var is_signing_in: bool = false  # went to the browser for that; the phone may close the game meanwhile


static func _static_init() -> void:
	load_all()


static func load_all() -> void:
	var saved := ConfigFile.new()
	saved.load(file)  # without a file, everything is empty
	name = str(saved.get_value("player", "name", ""))
	sent = str(saved.get_value("player", "sent", ""))
	key = str(saved.get_value("player", "key", ""))
	was_asked = bool(saved.get_value("player", "was_asked", false))
	was_refused = bool(saved.get_value("player", "was_refused", false))
	has_google = bool(saved.get_value("player", "has_google", false))
	is_signing_in = bool(saved.get_value("player", "is_signing_in", false))
	has_old = bool(saved.get_value("player", "has_old", true))
	has_old_nights = bool(saved.get_value("player", "has_old_nights", true))
	scores.clear()
	var waiting: Variant = saved.get_value("player", "scores", [])
	if waiting is Array:
		for one: Variant in waiting:
			if one is Dictionary and one.has_all(["list", "day", "points", "look"]):
				scores.append(one)
	hidden.clear()
	var unseen: Variant = saved.get_value("player", "hidden", [])
	if unseen is Array:
		hidden.assign(unseen.map(func(one: Variant) -> String: return str(one)))
	gone.clear()
	var keys: Variant = saved.get_value("player", "gone", [])
	if keys is Array:
		gone.assign(keys.map(func(one: Variant) -> String: return str(one)))


## The name without extra spaces, or "" when it's too short, too long or has other signs in it.
static func clean(text: String) -> String:
	var neat := RegEx.create_from_string(" +").sub(text.strip_edges(), " ", true)
	var form := RegEx.create_from_string("^[A-Za-z0-9À-ÖØ-öø-ÿ _.\\-]{%d,%d}$" % [SHORTEST, LONGEST])
	var has_letter := RegEx.create_from_string("[A-Za-z0-9À-ÿ]")
	return neat if form.search(neat) != null and has_letter.search(neat) != null else ""


static func needs_name() -> bool:
	return is_on and (was_refused or name == "" and not was_asked)


static func has_news() -> bool:
	return not gone.is_empty() or name != "" and not was_refused and (name != sent or not Ranks.next().is_empty())


static func choose(text: String) -> void:
	name = clean(text)
	was_asked = true
	was_refused = false
	make_key()
	add_old()
	keep()


static func make_key() -> void:
	if key == "":
		key = Crypto.new().generate_random_bytes(KEY_BYTES).hex_encode()
		keep()


## Once for every player: their bests from before.
static func add_old() -> void:
	if has_old and name != "":
		has_old = false
		Ranks.add_old()
		keep()
	if has_old_nights and name != "":
		has_old_nights = false
		Ranks.add_old_nights()
		keep()


## Not now: it stays in the settings.
static func skip() -> void:
	was_asked = true
	was_refused = false
	keep()


## The server has this name now. Meanwhile you may have chosen another one.
static func confirm(known: String) -> void:
	sent = known
	keep()


## What the server knows about you: another phone may have changed it. A new name that still waits here goes first.
static func use(known: String, with_google: bool) -> void:
	has_google = with_google
	if name == sent and known != "":
		name = known
		sent = known
		was_asked = true
		was_refused = false
	add_old()
	keep()


## Signed in: this is who you are from now on, whatever your name was on this phone.
static func sign_in(known: String) -> void:
	name = known
	sent = known
	is_signing_in = false
	use(known, true)


static func set_signing_in(is_so: bool) -> void:
	if is_signing_in != is_so:
		is_signing_in = is_so
		keep()


## The server doesn't know this player any more: it hears the name again first.
static func is_unknown() -> void:
	sent = ""
	if has_google:  # deleted on another phone, so not here again by itself
		name = ""
		key = ""
		scores.clear()
		has_google = false
		Friends.forget()
		has_old = true
		has_old_nights = true
	keep()


## Others found the name rude. It is hidden until there is another one.
static func must_rename() -> void:
	name = ""
	sent = ""
	was_refused = true
	keep()


## The name you had before comes back, if there was one.
static func refuse(refused: String) -> void:
	if name != refused:
		return
	name = sent
	was_refused = true
	keep()


## The server has to forget you. You keep your save, and aren't asked again.
static func leave() -> void:
	if key != "":
		gone.append(key)
	name = ""
	sent = ""
	key = ""
	has_google = false
	is_signing_in = false
	scores.clear()
	Friends.forget()
	has_old = true
	has_old_nights = true
	was_asked = true
	was_refused = false
	keep()


static func has_forgotten(old_key: String) -> void:
	gone.erase(old_key)
	keep()


static func hide_player(id: String) -> void:
	if not is_hidden(id):
		hidden.append(id)
		if hidden.size() > MOST_HIDDEN:
			hidden.pop_front()
		keep()


static func is_hidden(id: String) -> bool:
	return id in hidden


static func show_everybody() -> void:
	hidden.clear()
	keep()


## The save is deleted: as if the game was just installed.
static func start_over() -> void:
	leave()
	was_asked = false
	hidden.clear()
	keep()


static func keep() -> void:
	var saved := ConfigFile.new()
	saved.set_value("player", "name", name)
	saved.set_value("player", "sent", sent)
	saved.set_value("player", "key", key)
	saved.set_value("player", "gone", Array(gone, TYPE_NIL, &"", null))
	saved.set_value("player", "hidden", Array(hidden, TYPE_NIL, &"", null))
	saved.set_value("player", "scores", Array(scores, TYPE_NIL, &"", null))
	saved.set_value("player", "has_old", has_old)
	saved.set_value("player", "has_old_nights", has_old_nights)
	saved.set_value("player", "was_asked", was_asked)
	saved.set_value("player", "was_refused", was_refused)
	saved.set_value("player", "has_google", has_google)
	saved.set_value("player", "is_signing_in", is_signing_in)
	var problem := saved.save(file + NEW)
	if problem == OK:
		problem = DirAccess.rename_absolute(file + NEW, file)
	if problem != OK:
		push_warning("Your name wasn't kept: %s" % error_string(problem))
