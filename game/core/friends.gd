class_name Friends
extends RefCounted
## Your friends, as the server told it the last time. You give somebody your code, they ask, and you say yes. Nothing of
## this is kept on the phone, except the letter of somebody who asks: see Mail.

const ALL := "all"  # a gift for every friend who can still get one
const GOOD: Array[String] = ["asked", "friends", "given"]
const LETTERS := "23456789BCDFGHJKMNPQRSTVWXYZ"  # of a code, the same as on the server
const HALF := 3  # K7M-4QX

## What came of something you did, in words. The server has the same list, see friends.js; "" is no answer.
const RESULTS: Dictionary[String, String] = {
	"asked": "Asked! Now they have to say yes.",
	"friends": "You're friends now!",
	"code": "Nobody has this code.",
	"left": "They just left the village.",
	"self": "That's your own code. Give it to somebody else!",
	"full": "You have 50 friends or questions already. Remove one first.",
	"they_busy": "They have too many friends already.",
	"gone": "They aren't asking any more.",
	"refused": "",
	"removed": "",
	"given": "Your petal is on its way!",
	"already": "You gave one today. Tomorrow you can again!",
	"they_full": "They got 5 gifts today, more doesn't fit. Try again tomorrow!",
	"": "No answer. Do you have internet?",
}

class Friend:
	var id: String
	var name: String
	var look: String  ## who they played as the last time, with hat and colour
	var medal: int  ## see Ranks.Line
	var nights: Dictionary  ## the best of all time in each list, in points
	var at: int  ## when they asked
	var is_given: bool  ## you gave them a petal today

static var code: String = ""
static var all: Array[Friend] = []
static var asking: Array[Friend] = []  ## they wait for your yes
static var asked: Array[Friend] = []  ## you wait for theirs


static func use(sent: Dictionary) -> void:
	code = str(sent.get("code", ""))
	all = _read(sent.get("friends"))
	asking = _read(sent.get("asked"))
	asked = _read(sent.get("waiting"))


static func forget() -> void:
	use({})
	Mail.show_questions([])


static func find(id: String) -> Friend:
	for one: Friend in all:
		if one.id == id:
			return one
	return null


## "K7M-4QX"
static func written(plain: String) -> String:
	return plain.left(HALF) + "-" + plain.substr(HALF) if plain.length() > HALF else plain


## The code in what somebody typed or pasted, also in the middle of a message. "" when there is none.
static func code_in(text: String) -> String:
	var form := "[%s]{%d}" % [LETTERS, HALF]
	var found := RegEx.create_from_string("(?<![A-Z0-9])(%s)[- ]?(%s)(?![A-Z0-9])" % [form, form]).search(text.to_upper())
	return found.get_string(1) + found.get_string(2) if found != null else ""


static func message() -> String:
	return "My friend code in Knoflook Nights: " + written(code)


static func result_text(result: String) -> String:
	return RESULTS.get(result, RESULTS[""])


static func _read(list: Variant) -> Array[Friend]:
	var found: Array[Friend] = []
	if list is Array:
		for sent: Variant in list:
			if sent is Dictionary:
				var one := Friend.new()
				one.id = str(sent.get("id", ""))
				one.name = str(sent.get("name", ""))
				one.look = str(sent.get("look", "")).trim_suffix("/" + Ranks.HARD)
				one.medal = clampi(int(sent.get("medal", 0)), 0, 3)
				one.nights = sent.nights if sent.get("nights") is Dictionary else {}
				one.is_given = sent.get("given", false) == true
				one.at = int(sent.get("at", 0))
				found.append(one)
	return found
