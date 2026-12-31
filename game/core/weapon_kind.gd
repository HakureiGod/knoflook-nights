class_name WeaponKind
extends RefCounted
## One weapon's numbers, read from data/weapons.json.

const FILE := "res://data/weapons.json"
const EVOLVES_AT := 6  # the level from which a weapon can evolve or fuse; it can still go higher

var id: StringName
var name: String
var text: String  ## what it does, for its card
var attack: StringName  ## how it attacks; Arsenal knows which script that is
var helped_by: Array = []  ## the boosts that make it better, for "Works with" on the cards
var damage: int = 1
var damage_spread: int = 0  ## the damage is up to this much lower or higher
var damage_rest: float = 0.0  ## what rounding took off (or added): so 5% more also counts for a small weapon
var seconds: float = 1.0  ## from one hit to the next
var reach: float = 1.0  ## metres
var splash: float = 0.0  ## metres round the place where something thrown lands
var width: float = 0.0  ## of a swing in degrees, or of a line in metres to each side
var count: int = 1  ## how many are thrown or cast at once
var flies_on: int = 0  ## to how many more enemies something thrown goes after its first
var knockback: float = 0.0  ## metres
var kills_to_heal: int = 0  ## this many kills give one health back; 0 is never
var burn_seconds: float = 0.0  ## how long the ground, or somebody, burns
var burn_part: float = 0.0  ## the part of the damage the fire does, twice a second
var spit_seconds: float = 0.0  ## for a cloud that also spits: seconds between two rounds of count
var spit_reach: float = 0.0  ## metres
var spit_part: float = 1.0  ## times the damage of the cloud
var fuses: Array[StringName] = []  ## the two weapons it was, for a fusion
var evolves_from: StringName = &""  ## the weapon it was, for an evolution
var needs: StringName = &""  ## the charm that takes
var turn_seconds: float = 0.0  ## for a beam: once all round
var stay_seconds: float = 0.0  ## for a trail: how long a puff stays. Its radius is splash
var cloud_part: float = 1.0  ## for a trail: the part of the damage close to the hero, outside it
var burst_part: float = 0.0  ## for a trail: every third puff bursts, times the damage
var slow_part: float = 0.0  ## for a trail: how much slower everyone in it walks
var flash_part: float = 0.0  ## for a beam: after every turn it hurts everyone within splash, times the damage
var poison_seconds: float = 0.0  ## how long somebody is poisoned; 0 is no poison
var poison_part: float = 0.0  ## the part of the damage it does, twice a second
var poison_to: int = 0  ## when somebody poisoned dies, it jumps to this many others
var poison_reach: float = 0.0  ## metres; so far
var poison_jumps: int = 0  ## how many times it can go on like that
var poison_burst: float = 0.0  ## whoever dies of it bursts: everyone within poison_reach gets it, and this times the damage
var block_seconds: float = 0.0  ## for a shield: how long until it can stop a hit again; 0 is never
var stun_seconds: float = 0.0  ## how long whoever it hits stands dazed
var tip_part: float = 1.0  ## who is hit by its tip feels this many times the damage
var wood_part: float = 1.0  ## and who is made of wood this many times
var freeze_seconds: float = 0.0  ## how long whoever it hits is ice
var again_chance: float = 0.0  ## that it attacks twice; only a charm gives this
var riddle: String = ""  ## for a recipe you haven't found: a hint about what is missing
var unlocked_by: StringName = &""  ## the goal that lets it come as a card; &"" is from the start
var found_in: StringName = &""  ## the place where it lies hidden until you find it
var levels: Array = []  ## what level 2, 3 and so on add, each with a text for its card


static func load_all() -> Array[WeaponKind]:
	var weapons: Array[WeaponKind] = []
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for entry: Dictionary in data.weapons + data.evolutions + data.fusions:
		var weapon := WeaponKind.new()
		weapon.id = StringName(entry.id)
		weapon.name = entry.name
		weapon.text = entry.text
		weapon.attack = StringName(entry.attack)
		weapon.helped_by = entry.helped_by
		weapon.damage = int(entry.damage)
		weapon.damage_spread = int(entry.damage_spread)
		weapon.seconds = entry.seconds
		weapon.reach = entry.reach
		weapon.splash = entry.get("splash", 0.0)
		weapon.width = entry.get("width", 0.0)
		weapon.count = int(entry.get("count", 1))
		weapon.knockback = entry.knockback
		weapon.kills_to_heal = int(entry.get("kills_to_heal", 0))
		weapon.burn_seconds = entry.get("burn_seconds", 0.0)
		weapon.burn_part = entry.get("burn_part", 0.0)
		weapon.spit_seconds = entry.get("spit_seconds", 0.0)
		weapon.spit_reach = entry.get("spit_reach", 0.0)
		weapon.spit_part = entry.get("spit_part", 1.0)
		for part: String in entry.get("fuses", []):
			weapon.fuses.append(StringName(part))
		weapon.evolves_from = StringName(entry.get("from", ""))
		weapon.needs = StringName(entry.get("needs", ""))
		weapon.unlocked_by = StringName(entry.get("unlocked_by", ""))
		weapon.found_in = StringName(entry.get("found_in", ""))
		weapon.turn_seconds = entry.get("turn_seconds", 0.0)
		weapon.stay_seconds = entry.get("stay_seconds", 0.0)
		weapon.cloud_part = entry.get("cloud_part", 1.0)
		weapon.burst_part = entry.get("burst_part", 0.0)
		weapon.slow_part = entry.get("slow_part", 0.0)
		weapon.flash_part = entry.get("flash_part", 0.0)
		weapon.poison_seconds = entry.get("poison_seconds", 0.0)
		weapon.poison_part = entry.get("poison_part", 0.0)
		weapon.poison_to = int(entry.get("poison_to", 0))
		weapon.poison_reach = entry.get("poison_reach", 0.0)
		weapon.poison_jumps = int(entry.get("poison_jumps", 0))
		weapon.poison_burst = entry.get("poison_burst", 0.0)
		weapon.block_seconds = entry.get("block_seconds", 0.0)
		weapon.stun_seconds = entry.get("stun_seconds", 0.0)
		weapon.tip_part = entry.get("tip_part", 1.0)
		weapon.wood_part = entry.get("wood_part", 1.0)
		weapon.freeze_seconds = entry.get("freeze_seconds", 0.0)
		weapon.riddle = entry.get("riddle", "")
		weapon.levels = entry.get("levels", [])
		weapons.append(weapon)
	return weapons


static func find(kinds: Array[WeaponKind], wanted: StringName) -> WeaponKind:
	for one: WeaponKind in kinds:
		if one.id == wanted:
			return one
	return null


## An evolution or a fusion: a new one never comes as a card, but its next levels do.
func is_special() -> bool:
	return evolves_from != &"" or not fuses.is_empty()


## Whether it may come as a card: from the start, after its goal, or once you have found it.
func is_unlocked() -> bool:
	if unlocked_by == &"" and found_in == &"":
		return true
	return id in Memory.weapons or (unlocked_by != &"" and Goals.has_id(unlocked_by))


func most_levels() -> int:
	return levels.size() + 1


## The same weapon at a level, with these boosts (1 is no boost).
func at_level(level: int, damage_part: float = 1.0, reach_part: float = 1.0, pace_part: float = 1.0) -> WeaponKind:
	var better := WeaponKind.new()
	better.id = id
	better.name = name
	better.text = text
	better.levels = levels
	better.attack = attack
	better.helped_by = helped_by
	better.kills_to_heal = kills_to_heal
	better.burn_seconds = burn_seconds
	better.burn_part = burn_part
	better.spit_part = spit_part
	better.spit_reach = spit_reach * reach_part
	better.spit_seconds = spit_seconds / pace_part
	better.turn_seconds = turn_seconds / pace_part
	better.flash_part = flash_part
	better.stay_seconds = stay_seconds
	better.cloud_part = cloud_part
	better.burst_part = burst_part
	better.slow_part = slow_part
	better.poison_seconds = poison_seconds
	better.poison_part = poison_part
	better.poison_to = poison_to
	better.poison_reach = poison_reach
	better.poison_jumps = poison_jumps
	better.poison_burst = poison_burst
	better.block_seconds = block_seconds
	better.stun_seconds = stun_seconds
	better.freeze_seconds = freeze_seconds
	better.tip_part = tip_part
	better.wood_part = wood_part
	better.fuses = fuses
	better.evolves_from = evolves_from
	better.needs = needs
	better.splash = splash
	better.width = width
	better.count = count
	better.damage_spread = damage_spread
	better.knockback = knockback
	var full_damage := float(damage)
	better.reach = reach
	better.seconds = seconds
	for added: Dictionary in levels.slice(0, level - 1):
		full_damage += added.get("damage", 0.0)
		better.reach += added.get("reach", 0.0)
		better.splash += added.get("splash", 0.0)
		better.width += added.get("width", 0.0)
		better.knockback += added.get("knockback", 0.0)
		better.count += int(added.get("count", 0))
		better.seconds += added.get("seconds", 0.0)
		better.stay_seconds += added.get("stay_seconds", 0.0)
		better.block_seconds += added.get("block_seconds", 0.0)
		better.stun_seconds += added.get("stun_seconds", 0.0)
		better.tip_part += added.get("tip_part", 0.0)
		better.freeze_seconds += added.get("freeze_seconds", 0.0)
		better.burst_part += added.get("burst_part", 0.0)
		better.burn_seconds += added.get("burn_seconds", 0.0)
		better.poison_seconds += added.get("poison_seconds", 0.0)
		better.poison_to += int(added.get("poison_to", 0))
		better.poison_reach += added.get("poison_reach", 0.0)
	better.damage = roundi(full_damage * damage_part)
	better.damage_rest = full_damage * damage_part - better.damage
	better.reach *= reach_part
	better.splash *= reach_part
	better.seconds /= pace_part
	return better
