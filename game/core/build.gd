class_name Build
extends RefCounted
## What the hero has become this night: the level, the weapons and the charms.
##
## Every level offers three cards. Weapons and charms each have a number of slots; once those are full,
## only cards for what you already have come up.

const CHARM_FILE := "res://data/charms.json"
const CARDS := 3
const REROLLS := 2  # every night, and more with the garlic plant
const SKIPS := 3
const BANISHES := 2
const WEAPON_SLOTS := 4
const CHARM_SLOTS := 4
const MOST_CHARM_LEVEL := 5
## Cloves needed for the next level: a few at first, then more and more, because the horde grows too.
## A robot player that walks round and picks at random gets a level about every 25 seconds with these.
const FIRST_LEVEL := 6.0
const MORE_PER_LEVEL := 3.0
const EVER_MORE := 0.5
const LATE_FROM := 15  # from this level on the late horde would give a level every few seconds, so they need more
const LATE_MORE := 16.0
const LEAST_BOOST := 0.3  # however bad the deals
const GOLD := &"gold"  # the card of a treasure
const FIRST_GOLD := 20
const MORE_GOLD := 5  # for each treasure before it
const MOST_GOLD := 40
const START_WEAPON := &"garlic_cloud"

class Card:
	var id: StringName
	var name: String
	var text: String
	var level: int  ## the level it would get; 0 for the extra card, which has none
	var is_last: bool  ## complete with this one
	var can_evolve: bool = false  ## with this one the weapon is strong enough for it
	var is_evolution: bool = false
	var evolves: StringName = &""  ## for charms: the carried weapon that needs it to evolve
	var is_recipe_known: bool = false  ## whether you have made that evolution before
	var works_with: Array[StringName] = []  ## for charms: the carried weapons it helps

var level: int = 1
var gathered: float = 0.0  ## cloves since the last level
var gold: int = 0  ## found this night

var deals: Array[Deal] = []  ## made with the stranger this night

var weapon_slots: int = WEAPON_SLOTS  ## a daily run can have fewer
var card_count: int = CARDS  ## at every level-up
var gold_part: float = 1.0  ## a hard night pays more
var rerolls: int = REROLLS  ## how often the cards can still be swapped tonight
var skips: int = SKIPS  ## how often you can still take none
var banishes: int = BANISHES  ## how many cards you can still send away
var banished: Array[StringName] = []  ## what stays away for the rest of the night, also from chests
var lasting: Dictionary = {}  ## what the garlic plant gives, every night: what to which part

var _lent: StringName = &""  # what a shrine boosts for a while
var _lent_part: float = 0.0
var locked: Array[StringName] = []  ## weapons that don't come as a card yet
var _levels: Dictionary = {}  # id to level, for weapons and charms
var _weapons: Array[WeaponKind] = WeaponKind.load_all()
var _charms: Array = []
var _treasures: Array = []  # only found in special places; they take no slot and have one level
var _extra: Dictionary = {}
var _boosts: Dictionary = {}
var _gold_rest: float = 0.0
var _gold_offered: int = 0
var _luck := RandomNumberGenerator.new()


func _init(luck_seed: int = 1, start_weapon: StringName = START_WEAPON, start_level: int = 1, also: StringName = &"") -> void:
	_levels[start_weapon] = start_level
	if also != &"":
		_levels[also] = 1
	_luck.seed = luck_seed
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CHARM_FILE))
	_charms = data.charms
	_treasures = data.treasures
	_extra = data.extra


## Adds cloves. Returns how many levels that gave.
func gather(worth: float) -> int:
	gathered += worth * boost(&"cloves")
	var gained := 0
	while gathered >= needed():
		gathered -= needed()
		level += 1
		gained += 1
	return gained


func needed() -> float:
	var before := level - 1
	return FIRST_LEVEL + MORE_PER_LEVEL * before + EVER_MORE * before * before + LATE_MORE * maxi(0, level - LATE_FROM)


func level_of(id: StringName) -> int:
	return _levels.get(id, 0)


## 1 is normal, 1.3 is 30% more.
func boost(what: StringName) -> float:
	var lent := 1.0 + _lent_part if what == _lent else 1.0
	return maxf(LEAST_BOOST, 1.0 + _boosts.get(what, 0.0) + lasting.get(what, 0.0)) * lent


## The same for what is nothing without a charm: 0.08 is 8%.
func extra(what: StringName) -> float:
	return boost(what) - 1.0


## Adds gold that was found, with its boost, and returns how much that came to. What is less than one coin counts
## with the next.
func earn(found: int) -> int:
	var exact := found * boost(&"gold") * gold_part + _gold_rest
	var whole := floori(exact + 0.0001)
	_gold_rest = exact - whole
	gold += whole
	return whole


func weapon(id: StringName) -> WeaponKind:
	for one: WeaponKind in _weapons:
		if one.id == id:
			var found := one.at_level(level_of(id), boost(&"damage"), boost(&"reach"), boost(&"pace"))
			found.burn_seconds *= (1.0 + lasting.get(&"burning", 0.0)) * boost(&"staying")
			found.stay_seconds *= boost(&"staying")
			found.poison_seconds *= boost(&"staying")
			if &"push" in found.helped_by:
				found.knockback *= boost(&"push")
			if &"again" in found.helped_by:
				found.again_chance = extra(&"again")
			if found.attack == &"light":
				found.turn_seconds /= 1.0 + lasting.get(&"beam_turn", 0.0)
				found.reach *= 1.0 + lasting.get(&"beam_reach", 0.0)
			var more := int(lasting.get(&"pierce", 0))
			if found.attack == &"thrown":
				found.flies_on = more
			elif found.attack == &"circling":
				found.count += more
			return found
	return null


## Everything the hero fights with, at its level and with every boost.
func weapons() -> Array[WeaponKind]:
	var owned: Array[WeaponKind] = []
	for one: WeaponKind in _weapons:
		if level_of(one.id) > 0:
			owned.append(weapon(one.id))
	return owned


## The charms the hero carries, with what was found in a dungeon at the end.
func charm_ids() -> Array[StringName]:
	var owned: Array[StringName] = []
	for charm: Dictionary in _charms + _treasures:
		if level_of(charm.id) > 0:
			owned.append(StringName(charm.id))
	return owned


## A few different cards. When there's little left to improve, the extra card fills in.
func offer() -> Array[Card]:
	var cards := _possible()
	for i: int in range(cards.size() - 1, 0, -1):  # shuffled with our own luck, so a seed repeats a night
		var other := _luck.randi() % (i + 1)
		var kept := cards[i]
		cards[i] = cards[other]
		cards[other] = kept
	if cards.size() < card_count:
		cards.append(_card(_extra, 0))
	return cards.slice(0, card_count)


## Other cards than these, as far as there are others. Costs one reroll.
func swap(old: Array[Card]) -> Array[Card]:
	rerolls -= 1
	var ids := old.map(func(card: Card) -> StringName: return card.id)
	var cards := _possible()
	cards.shuffle()
	var fresh := cards.filter(func(card: Card) -> bool: return card.id not in ids)
	fresh.append_array(cards.filter(func(card: Card) -> bool: return card.id in ids))
	if fresh.size() < card_count:
		fresh.append(_card(_extra, 0))
	return fresh.slice(0, card_count)


## Sends one of these cards away for the rest of the night. Another one takes its place, as long as there are others.
func banish(id: StringName, cards: Array[Card]) -> Array[Card]:
	banishes -= 1
	banished.append(id)
	var shown := cards.map(func(card: Card) -> StringName: return card.id)
	var others := _possible().filter(func(card: Card) -> bool: return card.id not in shown)
	var left: Array[Card] = []
	for card: Card in cards:
		if card.id != id:
			left.append(card)
		elif not others.is_empty():
			left.append(others[_luck.randi() % others.size()])
		elif StringName(_extra.id) not in shown:
			left.append(_card(_extra, 0))
	return left


## The weapons the hero doesn't have yet, to begin the night with one of them.
func offer_weapons() -> Array[Card]:
	var cards := _possible().filter(func(card: Card) -> bool:
		return card.level == 1 and _weapons.any(func(one: WeaponKind) -> bool: return one.id == card.id))
	return cards.slice(0, CARDS)


## What is under an X: a weapon, a charm and gold. A new weapon as long as there is a free slot. number: how many treasures
## there were before. Once nothing is left to improve there are only two.
func offer_gifts(number: int) -> Array[Card]:
	var weapon_cards: Array[Card] = []
	var charm_cards: Array[Card] = []
	for card: Card in _possible():
		if _weapons.any(func(one: WeaponKind) -> bool: return one.id == card.id):
			weapon_cards.append(card)
		else:
			charm_cards.append(card)
	var fresh := weapon_cards.filter(func(card: Card) -> bool: return card.level == 1)
	if not fresh.is_empty():
		weapon_cards = fresh
	var gifts: Array[Card] = []
	for cards: Array[Card] in [weapon_cards, charm_cards]:
		if not cards.is_empty():
			gifts.append(cards[_luck.randi() % cards.size()])
	if gifts.size() < 2:
		gifts.append(_card(_extra, 0))
	_gold_offered = mini(FIRST_GOLD + MORE_GOLD * number, MOST_GOLD)
	var worth := floori(_gold_offered * boost(&"gold") * gold_part + 0.0001)
	gifts.append(_card({"id": GOLD, "name": "%d gold" % worth, "text": "For the merchant or the garlic plant"}, 0))
	return gifts


func choose(id: StringName) -> void:
	if id == GOLD:
		earn(_gold_offered)
		return
	for charm: Dictionary in _charms + [_extra]:
		if StringName(charm.id) == id:
			var what := StringName(charm.boosts)
			_boosts[what] = _boosts.get(what, 0.0) + (charm.part if level_of(id) == 0 else charm.get("more", charm.part))
	if id != StringName(_extra.id):
		_levels[id] = level_of(id) + 1


## Straight to this level, 0 to take it away, whatever the slots say: only to try things. A charm's boost goes with it.
func set_level(id: StringName, wanted: int) -> void:
	for charm: Dictionary in _charms:
		if StringName(charm.id) == id:
			var what := StringName(charm.boosts)
			_boosts[what] = _boosts.get(what, 0.0) + _worth(charm, wanted) - _worth(charm, level_of(id))
	if wanted > 0:
		_levels[id] = wanted
	else:
		_levels.erase(id)


## What a charm gives at a level, all together.
func _worth(charm: Dictionary, at: int) -> float:
	return charm.part + charm.get("more", charm.part) * (at - 1) if at > 0 else 0.0


## Takes up something unique, and returns what it is.
func take_treasure(id: StringName) -> Card:
	_levels[id] = 1
	for treasure: Dictionary in _treasures:
		if StringName(treasure.id) == id:
			return _card(treasure, 1, true)
	return null


## Takes up a weapon that was found, also when there is no slot left. Returns its card.
func take_weapon(id: StringName) -> Card:
	locked.erase(id)
	for one: WeaponKind in _weapons:
		if one.id == id:
			if level_of(id) < one.most_levels():
				choose(id)
			return _card({"id": one.id, "name": one.name, "text": one.text}, level_of(id))
	return null


## For a while, on top of everything else: 1 is double. Nothing takes it back.
func lend(what: StringName = &"", part: float = 0.0) -> void:
	_lent = what
	_lent_part = part


## Its health is for whoever keeps the hero's health.
func make_deal(deal: Deal) -> void:
	deals.append(deal)
	for what: StringName in deal.boosts:
		_boosts[what] = _boosts.get(what, 0.0) + deal.boosts[what]


## Improves what the hero carries this many times, by luck, and returns what that was. Fewer when nothing
## is left to improve.
func improve(times: int) -> Array[Card]:
	var improved: Array[Card] = []
	for turn: int in times:
		var cards := _possible().filter(func(one: Card) -> bool: return one.level > 1)
		if cards.is_empty():
			break
		var card: Card = cards[_luck.randi() % cards.size()]
		choose(card.id)
		improved.append(card)
	return improved


## The next level of every carried weapon that isn't complete.
func next_weapon_levels() -> Array[Card]:
	return _possible().filter(func(card: Card) -> bool:
		return card.level > 1 and _weapons.any(func(one: WeaponKind) -> bool: return one.id == card.id))


## The weapons that will evolve in the next chests: strong enough, and with their charm.
func ready_to_evolve() -> Array[StringName]:
	var ready: Array[StringName] = []
	for one: WeaponKind in _weapons:
		if one.evolves_from != &"" and level_of(one.needs) > 0 and _is_strong(one.evolves_from):
			ready.append(one.evolves_from)
	return ready


## Turns the first weapon that is ready into its evolution, in the same slot, but none of the kept ones.
## Returns what it became, or null.
func evolve(kept: Array[StringName] = []) -> Card:
	var ready := ready_to_evolve().filter(func(id: StringName) -> bool: return id not in kept)
	if ready.is_empty():
		return null
	var evolution := evolution_of(ready[0])
	var more := _levels_above(evolution.evolves_from)
	_levels.erase(evolution.evolves_from)
	_levels[evolution.id] = 1 + more
	var card := _card({"id": evolution.id, "name": evolution.name, "text": evolution.text}, 1, true)
	card.is_evolution = true
	return card


## The fusions whose two weapons are both strong enough. Evolved weapons can't fuse: it's one or the other.
func ready_to_fuse() -> Array[WeaponKind]:
	var ready: Array[WeaponKind] = []
	for one: WeaponKind in fusions():
		if one.fuses.all(_is_strong):
			ready.append(weapon(one.id))
	return ready


func fusions() -> Array[WeaponKind]:
	return _weapons.filter(func(one: WeaponKind) -> bool: return not one.fuses.is_empty())


## Two weapons become one, which frees a slot.
func fuse(id: StringName) -> void:
	var more := 0
	for part: StringName in weapon(id).fuses:
		more = maxi(more, _levels_above(part))
		_levels.erase(part)
	_levels[id] = 1 + more


func evolution_of(id: StringName) -> WeaponKind:
	for one: WeaponKind in _weapons:
		if one.evolves_from == id:
			return one
	return null


## Whether it is an evolution or a fusion.
func is_special(id: StringName) -> bool:
	return _weapons.any(func(one: WeaponKind) -> bool: return one.id == id and one.is_special())


## Whether this weapon can't get any better.
func is_complete(id: StringName) -> bool:
	return _weapons.any(func(one: WeaponKind) -> bool: return one.id == id and level_of(id) == one.most_levels())


func _is_strong(id: StringName) -> bool:
	return level_of(id) >= WeaponKind.EVOLVES_AT


## The levels a weapon got after it could evolve are not lost when it does.
func _levels_above(id: StringName) -> int:
	return maxi(0, level_of(id) - WeaponKind.EVOLVES_AT)


## Evolutions only come out of chests and fusions from the Anvil. A weapon that was used up doesn't come back.
func comes_as_card(one: WeaponKind) -> bool:
	return not one.is_special() and not _weapons.any(func(other: WeaponKind) -> bool:
		return level_of(other.id) > 0 and (other.evolves_from == one.id or one.id in other.fuses))


## Whether it can evolve or fuse at all.
func _has_future(one: WeaponKind) -> bool:
	return _weapons.any(func(other: WeaponKind) -> bool: return other.evolves_from == one.id or one.id in other.fuses)


func _possible() -> Array[Card]:
	var cards: Array[Card] = []
	var armed := weapons().size()
	for one: WeaponKind in _weapons:
		if one.id in banished:
			continue
		var next := level_of(one.id) + 1
		if next <= one.most_levels() and (next > 1 or (comes_as_card(one) and armed < weapon_slots and one.id not in locked)):
			var text: String = one.text if next == 1 else one.levels[next - 2].text
			var card := _card({"id": one.id, "name": one.name, "text": text}, next, next == one.most_levels())
			card.can_evolve = next == WeaponKind.EVOLVES_AT and _has_future(one)
			cards.append(card)
	var owned := _charms.filter(func(charm: Dictionary) -> bool: return level_of(charm.id) > 0).size()
	for charm: Dictionary in _charms:
		if StringName(charm.id) in banished:
			continue
		var next := level_of(charm.id) + 1
		if next <= MOST_CHARM_LEVEL and (next > 1 or owned < CHARM_SLOTS):
			cards.append(_card(charm, next, next == MOST_CHARM_LEVEL))
	return cards


## What an item is called.
static func name_of_charm(id: StringName) -> String:
	for charm: Dictionary in Build.new()._charms:
		if charm.id == id:
			return charm.name
	return ""


func _card(from: Dictionary, card_level: int, is_last: bool = false) -> Card:
	var card := Card.new()
	card.id = StringName(from.id)
	card.name = from.name
	card.text = from.texts[card_level - 2] if card_level > 1 and from.has("texts") else from.text
	card.level = card_level
	card.is_last = is_last
	if from.has("boosts"):
		for one: WeaponKind in weapons():
			if from.get("helps", from.boosts) in one.helped_by:
				card.works_with.append(one.id)
	for one: WeaponKind in _weapons:
		if one.needs == card.id and level_of(one.evolves_from) > 0:
			card.evolves = one.evolves_from
			card.is_recipe_known = Recipes.has(one.id)
	return card
