class_name BoardCard
extends VillageCard
## The board in the village: all the lists of the best players, and your friends.

signal chosen(list: String)  ## one of those in Ranks
signal wants_friends


func begin() -> void:
	ListScreen.clear(_list)
	_list.add_child(ListScreen.centred("The best players", 38, Color.WHITE))
	for place: Places.Place in Places.all:
		if Places.is_open(place.id):
			_add_button(place.name, false, chosen.emit.bind(Ranks.night_list(place.id)))
	_add_button("Daily run", false, chosen.emit.bind(Ranks.DAILY))
	_add_button("Boss rush", false, chosen.emit.bind(Ranks.RUSH))
	_add_button("Your friends", false, wants_friends.emit)
	_add_button("Back", true, close)
	show()
