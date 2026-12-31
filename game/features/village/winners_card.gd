class_name WinnersCard
extends VillageCard
## Under the statue: who was number one last week, in every list.


func begin(winners: Array[Winners.Winner]) -> void:
	ListScreen.clear(_list)
	_list.add_child(ListScreen.centred("Last week's best", 36, LevelCard.GOLD))
	for one: Winners.Winner in winners:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		row.add_child(ListScreen.make_face(one.look))
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", 0)
		words.add_child(ListScreen.make_name(one.name, 34 if one.name.length() <= 11 else 28, Color.WHITE))
		words.add_child(ListScreen.make_word("in " + Ranks.name_of(one.list), 26, ListScreen.GREY))
		row.add_child(words)
		row.add_child(ShopScreen.make_picture("medals/medal_1", Vector2.ONE * 48.0))
		_list.add_child(row)
	_list.add_child(ListScreen.centred("Every day somebody else of them stands here." if winners.size() > 1
			else "Be the best in a list this week, and next week you stand here!", 26, ListScreen.GREY))
	_add_button("Back", true, close)
	show()
