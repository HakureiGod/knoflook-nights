class_name Mail
extends RefCounted
## Letters: a hello from everybody who comes to the fire, a gift when all three goals of a day are done, and news about
## the game. The server sends the prizes of a week, see Ranks. The texts are in data/mail.json, and Memory keeps which ones you got. The newest is first.

const FILE := "res://data/mail.json"
const MOST := 20  # letters that are kept; one with a gift in it never goes away
const HELLO := "hello_"
const DAY := "day_"
const NEWS := "news_"
const PRIZE := "prize_"  # and the week
const FRIEND := "friend_"  # and who asks
const GIFT := "gift_"  # and the day and who gave it: gift_20800_abc
const GIFTS_KNOWN := 40  # days; the server keeps them for a shorter time
const MOST_PETALS := 100
const FRIEND_PICTURE := "heroes/garlic_blue_left"
const FIRST_WRITER := "merchant"  # when you don't know anybody yet

class Letter:
	var id: String  ## what it is about, once ever
	var from: String  ## in the list of people
	var number: int = 0  ## which text, of those for a day; for a prize the place
	var about: String = ""  ## the list of a prize, or the name of a friend, or of who asks to be one
	var gold: int = 0  ## the gift
	var petals: int = 0
	var is_read: bool = false
	var is_taken: bool = false  ## the gift


	## Somebody asks to be friends: the server knows them by this. Or "".
	func asked_by() -> String:
		return id.trim_prefix(FRIEND) if id.begins_with(FRIEND) else ""


	## The friend who gave you this, or "".
	func given_by() -> String:
		return id.trim_prefix(GIFT).get_slice("_", 1) if id.begins_with(GIFT) else ""


	func has_gift() -> bool:
		return not is_taken and gold + petals > 0


	func to_dictionary() -> Dictionary:
		return {"id": id, "from": from, "number": number, "about": about, "gold": gold, "petals": petals, "read": is_read, "taken": is_taken}

static var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))


static func letters() -> Array[Letter]:
	var found: Array[Letter] = []
	for saved: Variant in Memory.mail:
		if not saved is Dictionary:
			continue
		var letter := Letter.new()
		letter.id = str(saved.get("id", ""))
		letter.from = str(saved.get("from", FIRST_WRITER))
		letter.number = int(saved.get("number", 0))
		letter.about = str(saved.get("about", ""))
		letter.gold = maxi(0, int(saved.get("gold", 0)))
		letter.petals = maxi(0, int(saved.get("petals", 0)))
		letter.is_read = bool(saved.get("read", false))
		letter.is_taken = bool(saved.get("taken", false))
		found.append(letter)
	return found


## Whether there is a letter that you haven't read, or with a gift still in it.
static func is_news() -> bool:
	return letters().any(func(letter: Letter) -> bool: return not letter.is_read or letter.has_gift())


## Call it at the camp, after Daily.refresh(): brings what has come since the last time.
static func refresh() -> void:
	var new: Array[Letter] = []
	var had := Memory.had_mail.duplicate()
	var is_first_time := Memory.is_new and Memory.best == null
	for news: Dictionary in _data.news:
		var id: String = NEWS + news.id
		if StringName(id) in had:
			continue
		had.append(StringName(id))
		if not is_first_time:  # to somebody who has just begun, nothing is new
			new.append(_write(id, news.from))
	for who: Characters.Character in Characters.all:
		var id := HELLO + String(who.id)
		if StringName(id) not in had and _data.people.get(String(who.id), {}).has("hello") and Characters.has_come(who):
			had.append(StringName(id))
			new.append(_write(id, String(who.id)))
	if not Daily.today.is_empty() and Daily.left().is_empty():
		var day := Daily.day()
		var id := DAY + str(day)
		if StringName(id) not in had:
			had = had.filter(func(one: StringName) -> bool: return not one.begins_with(DAY))  # only the last one matters
			had.append(StringName(id))
			new.append(_thank(id, day))
	if had.size() == Memory.had_mail.size() and new.is_empty():
		return
	new.reverse()  # the gift on top
	_keep(new + letters(), had)


## Somebody you know, but not who plays: they would write to themselves.
static func _thank(id: String, day: int) -> Letter:
	var writers: Array[String] = [FIRST_WRITER]
	for who: Characters.Character in Characters.all:
		if who != Characters.current() and _data.people.has(String(who.id)) and Characters.has_come(who):
			writers.append(String(who.id))
	var letter := _write(id, writers[day % writers.size()])
	letter.number = day / writers.size()
	letter.gold = int(_data.gift.gold)
	letter.petals = int(_data.gift.petals)
	return letter


## Prizes from the server: {week, list, place, petals}, the oldest first. It may tell them more than once. Returns
## whether a letter came.
static func bring(prizes: Array) -> bool:
	var new: Array[Letter] = []
	var had := Memory.had_mail.duplicate()
	for prize: Variant in prizes:
		if not prize is Dictionary or not prize.has_all(["week", "list", "place", "petals"]):
			continue
		var id := PRIZE + str(int(prize.week))
		if StringName(id) in had:
			continue
		had.append(StringName(id))
		var letter := _write(id, FIRST_WRITER)
		letter.number = maxi(1, int(prize.place))
		letter.about = str(prize.list)
		letter.petals = clampi(int(prize.petals), 0, MOST_PETALS)
		new.push_front(letter)
	if not new.is_empty():
		_keep(new + letters(), had)
	return not new.is_empty()


## A letter from everybody who asks to be friends now, and from nobody else any more. Returns whether that changed something.
static func show_questions(asking: Array[Friends.Friend]) -> bool:
	var before := letters()
	var all := before.filter(func(letter: Letter) -> bool:
		return letter.asked_by() == "" or asking.any(func(one: Friends.Friend) -> bool: return one.id == letter.asked_by()))
	var is_changed := all.size() != before.size()
	for one: Friends.Friend in asking:
		if not all.any(func(letter: Letter) -> bool: return letter.asked_by() == one.id):
			var letter := _write(FRIEND + one.id, FIRST_WRITER)
			letter.about = one.name
			all.push_front(letter)
			is_changed = true
	if is_changed:
		_keep(all, Memory.had_mail)
	return is_changed


## Petals from friends: {day, id, name, look, petals}, the oldest first. It may be told more than once. Returns whether a
## letter came.
static func unpack(gifts: Array) -> bool:
	var new: Array[Letter] = []
	var last := 0
	for gift: Variant in gifts:
		if gift is Dictionary and gift.has_all(["day", "id", "name", "petals"]):
			last = maxi(last, int(gift.day))
	var had := Memory.had_mail.filter(func(one: StringName) -> bool:  # of the oldest it is sure that they don't come again
		return last == 0 or not one.begins_with(GIFT) or int(one.trim_prefix(GIFT).get_slice("_", 0)) > last - GIFTS_KNOWN)
	for gift: Variant in gifts:
		if not gift is Dictionary or not gift.has_all(["day", "id", "name", "petals"]):
			continue
		var id := "%s%d_%s" % [GIFT, int(gift.day), str(gift.id)]
		if StringName(id) in had:
			continue
		had.append(StringName(id))
		var letter := _write(id, str(gift.get("look", "")).get_slice("/", 0))
		letter.number = int(gift.day) + absi(str(gift.id).hash() % 100)
		letter.about = str(gift.name)
		letter.petals = clampi(int(gift.petals), 0, MOST_PETALS)
		new.push_front(letter)
	if not new.is_empty():
		_keep(new + letters(), had)
	return not new.is_empty()


static func read(id: String) -> void:
	var all := letters()
	for letter: Letter in all:
		if letter.id == id and not letter.is_read:
			letter.is_read = true
			_keep(all, Memory.had_mail)


## Returns whether there was a gift in it.
static func take(id: String) -> bool:
	var all := letters()
	for letter: Letter in all:
		if letter.id == id and letter.has_gift():
			letter.is_taken = true
			_keep(all, Memory.had_mail, letter.gold, letter.petals)
			return true
	return false


static func title_of(letter: Letter) -> String:
	return _words(letter).title


static func text_of(letter: Letter) -> String:
	return _words(letter).text


static func name_of(letter: Letter) -> String:
	if letter.asked_by() + letter.given_by() != "":
		return letter.about
	var who := Characters.find(StringName(letter.from))
	return who.name if who != null else str(_data.people.get(letter.from, {}).get("name", "Somebody"))


## In assets/art, without .png.
static func picture_of(letter: Letter) -> String:
	if letter.asked_by() != "":
		return FRIEND_PICTURE
	var who := Characters.find(StringName(letter.from))
	return who.picture if who != null else str(_data.people.get(letter.from, {}).get("picture", FRIEND_PICTURE if letter.given_by() != "" else "mail/letter"))


static func _words(letter: Letter) -> Dictionary:
	var person: Dictionary = _data.people.get(letter.from, {})
	if letter.id.begins_with(HELLO) and person.has("hello"):
		return person.hello
	if letter.id.begins_with(DAY) and person.has("daily"):
		return person.daily[posmod(letter.number, person.daily.size())]
	if letter.asked_by() != "":
		return {"title": _data.friend.title, "text": _data.friend.text.format({"name": letter.about})}
	if letter.given_by() != "":
		var words: Dictionary = _data.gifts[posmod(letter.number, _data.gifts.size())]
		return {"title": words.title, "text": words.text.format({"name": letter.about})}
	if letter.id.begins_with(PRIZE):
		for words: Dictionary in _data.prizes:
			if letter.number <= int(words.up_to) or words == _data.prizes[-1]:
				var filled := {"place": Ranks.ordinal(letter.number), "list": Ranks.name_of(letter.about)}
				return {"title": words.title.format(filled), "text": words.text.format(filled)}
	for news: Dictionary in _data.news:
		if letter.id == NEWS + news.id:
			return news
	return {"title": "A wet letter", "text": "The rain has washed all the words away."}  # no longer in the game


static func _write(id: String, from: String) -> Letter:
	var letter := Letter.new()
	letter.id = id
	letter.from = from
	return letter


## The oldest make room, but not with a gift in them.
static func _keep(all: Array, had: Array[StringName], extra_gold: int = 0, extra_petals: int = 0) -> void:
	for number: int in range(all.size() - 1, -1, -1):
		if all.size() > MOST and not all[number].has_gift() and all[number].asked_by() == "":
			all.remove_at(number)
	Memory.keep_mail(all.map(func(letter: Letter) -> Dictionary: return letter.to_dictionary()), had, extra_gold, extra_petals)
