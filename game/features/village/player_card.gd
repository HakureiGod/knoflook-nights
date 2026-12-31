class_name PlayerCard
extends VillageCard
## Somebody you tapped in the village: who they are, and what you can do about it.

const GREY := Color("a29cb8")

var _sounds: Sounds
var _online: Online
var _guest: VillageLine.Guest
var _is_asking: bool = false


func _init(sounds: Sounds, online: Online) -> void:
	super()
	_sounds = sounds
	_online = online
	_online.befriended.connect(_hear)


func begin(guest: VillageLine.Guest) -> void:
	_guest = guest
	_is_asking = false
	_fill()
	show()


## They left the village.
func forget(number: int) -> void:
	if visible and _guest.number == number and not _is_asking:
		close()


func _fill() -> void:
	ListScreen.clear(_list)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	head.add_child(ListScreen.make_face(_guest.look))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(ListScreen.make_name(_guest.name, 40 if _guest.name.length() <= 11 else 32, Color.WHITE))
	words.add_child(ListScreen.make_word(Wardrobe.who_in(_guest.look).name, 28, GREY))
	head.add_child(words)
	if _guest.medal > 0:
		head.add_child(ShopScreen.make_picture("medals/medal_%d" % _guest.medal, Vector2.ONE * 64.0))
	_list.add_child(head)
	if Friends.find(_guest.id) != null:
		_list.add_child(ListScreen.centred("You're friends!", 30, NameTags.FRIEND))
	else:
		_add_button("Ask to be friends", true, _ask)
	_add_button("Hide", false, _hide_them)
	_add_button("Report name", false, _report)
	_add_button("Back", false, close)


func _ask() -> void:
	_sounds.play(&"choose")
	_is_asking = true
	_tell("One moment...")
	_online.ask_in_village(_guest.id)


func _hear(result: String) -> void:
	if not visible or not _is_asking or result == Online.JUST_LOOKED:
		return
	_is_asking = false
	if result in Friends.GOOD:
		_sounds.play(&"power")
	else:
		_sounds.buzz(30)
	_tell(Friends.result_text(result))


func _hide_them() -> void:
	Account.hide_player(_guest.id)
	_sounds.play(&"poof")
	_tell("You don't see %s any more. With the emotes you find a button to undo that." % _guest.name)


func _report() -> void:
	_online.report(_guest.id)
	_sounds.play(&"poof")
	_tell("Thank you! If enough players say so, this name disappears.")


func _tell(text: String) -> void:
	ListScreen.clear(_list)
	_list.add_child(ListScreen.centred(text, 34, Color.WHITE))
	_add_button("Back", true, close)
