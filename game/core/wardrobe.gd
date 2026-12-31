class_name Wardrobe
extends RefCounted
## Hats and colours, for golden petals. They change nothing but your looks. A hat you buy once fits everybody, a colour
## belongs to one character. The list is data/looks.json; Memory keeps what you have and what everybody wears.

const FILE := "res://data/looks.json"

class Look:
	var id: StringName
	var name: String
	var price: int  ## golden petals
	var is_from_village: bool  ## a hat that is only for sale there
	var to: Array[Color] = []  ## of a colour: instead of the character's own shades


class Outfit:
	var hat: StringName
	var colour: StringName

	func _init(new_hat: StringName = &"", new_colour: StringName = &"") -> void:
		hat = new_hat
		colour = new_colour

static var hats: Array[Look] = []
static var colours: Dictionary[StringName, Array] = {}  ## of each character
static var people: Dictionary = _load_all()  ## how each character is dressed: Dress reads it


static func hat(id: StringName) -> Look:
	return _find(hats, id)


static func colour(one: Characters.Character, id: StringName) -> Look:
	return _find(colours[one.id], id)


static func has(look: Look) -> bool:
	return String(look.id) in _owned()


static func can_buy(look: Look) -> bool:
	return not has(look) and Memory.petals >= look.price


## Returns whether it was bought.
static func buy(look: Look) -> bool:
	if not can_buy(look):
		return false
	var kept := Memory.looks.duplicate(true)
	kept.owned = _owned() + [String(look.id)]
	Memory.keep_looks(kept, Memory.petals - look.price)
	return true


## What they wear, as far as it is there and yours.
static func worn_by(one: Characters.Character) -> Outfit:
	var worn: Variant = Memory.looks.get("worn", {})
	var kept: Variant = worn.get(String(one.id), []) if worn is Dictionary else []
	var outfit := Outfit.new()
	if kept is Array and kept.size() == 2:
		var on_head := hat(StringName(str(kept[0])))
		var paint := colour(one, StringName(str(kept[1])))
		outfit.hat = on_head.id if on_head != null and has(on_head) else &""
		outfit.colour = paint.id if paint != null and has(paint) else &""
	return outfit


static func wear(one: Characters.Character, outfit: Outfit) -> void:
	var kept := Memory.looks.duplicate(true)
	var worn: Dictionary = kept.get("worn", {}) if kept.get("worn", {}) is Dictionary else {}
	worn[String(one.id)] = [String(outfit.hat), String(outfit.colour)]
	kept.worn = worn
	Memory.keep_looks(kept, Memory.petals)


## Somebody and what they wear, in one word.
static func key_of(one: Characters.Character) -> String:
	var outfit := worn_by(one)
	return "%s/%s/%s" % [one.id, outfit.hat, outfit.colour]


## Who that is. Somebody from a newer game looks like the garlic.
static func who_in(key: String) -> Characters.Character:
	var who := Characters.find(StringName(key.get_slice("/", 0)))
	return who if who != null else Characters.find(Characters.FIRST)


## And what they wear, as far as this game knows it.
static func outfit_in(key: String) -> Outfit:
	var parts := key.split("/")
	var outfit := Outfit.new()
	if parts.size() == 3 and Characters.find(StringName(parts[0])) != null:
		if hat(StringName(parts[1])) != null:
			outfit.hat = StringName(parts[1])
		if colour(who_in(key), StringName(parts[2])) != null:
			outfit.colour = StringName(parts[2])
	return outfit


static func _owned() -> Array:
	var owned: Variant = Memory.looks.get("owned", [])
	return owned if owned is Array else []


static func _find(looks: Array, id: StringName) -> Look:
	for look: Look in looks:
		if look.id == id:
			return look
	return null


static func _load_all() -> Dictionary:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for entry: Dictionary in data.hats:
		hats.append(_read(entry))
	for id: String in data.characters:
		colours[StringName(id)] = data.characters[id].colours.map(_read)
	return data.characters


static func _read(entry: Dictionary) -> Look:
	var look := Look.new()
	look.id = StringName(entry.id)
	look.name = entry.name
	look.price = int(entry.price)
	look.is_from_village = entry.get("village", false)
	for shade: String in entry.get("to", []):
		look.to.append(Color(shade))
	return look
