class_name CharactersScreen
extends ColorRect
## Who plays: everybody in rows, and a card about the one you tapped with what they start with, their special and
## their best night. There you choose them, or buy them once they have come to the fire.

signal chosen
signal changed  ## gold was spent
signal dressed  ## somebody wears something else
signal closed

const GUARD_SECONDS := 0.3
const SIDE := 36.0
const COLUMNS := 4
const TILE := Vector2(151.0, 164.0)
const GAP := 14.0
const FIGURE := Vector2(114.0, 128.0)
const TOP := 176.0
const DONE_HEIGHT := 96.0
const GREY := Color("95a0bd")
const TEXT := Color("c8d3e0")
const TOO_MUCH := Color("ff7a6a")
const DARK := Color("14161f")

var _sounds: Sounds
var _open_since: int = 0
var _shown: Characters.Character
var _tiles: Dictionary[StringName, Button] = {}
var _figures: Dictionary[StringName, Figure] = {}
var _purse := Purse.new(44)
var _card := PanelContainer.new()
var _lines := VBoxContainer.new()
var _wardrobe: WardrobeScreen


func _init(sounds: Sounds) -> void:
	_sounds = sounds
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = DARK
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var all := VBoxContainer.new()
	all.set_anchors_preset(Control.PRESET_FULL_RECT)
	all.offset_left = SIDE
	all.offset_right = -SIDE
	all.offset_top = 34.0
	all.offset_bottom = -40.0
	all.add_theme_constant_override("separation", 18)
	add_child(all)
	var title := LevelCard.make_line("Who plays?", 60, Color.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	all.add_child(title)
	_purse.alignment = BoxContainer.ALIGNMENT_CENTER
	all.add_child(_purse)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for way: String in ["h_separation", "v_separation"]:
		grid.add_theme_constant_override(way, int(GAP))
	all.add_child(grid)
	for one: Characters.Character in Characters.all:
		grid.add_child(_make_tile(one))
	var box := LevelCard.make_box(Color("1d2230"), Color("4a4f60"))
	box.set_content_margin_all(26.0)
	_card.add_theme_stylebox_override("panel", box)
	_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lines.add_theme_constant_override("separation", 12)
	_card.add_child(_lines)
	all.add_child(_card)
	var done := _make_button("Done", 40, false, func() -> void:
		if not _is_too_soon():
			close())
	done.custom_minimum_size.y = DONE_HEIGHT
	all.add_child(done)
	_wardrobe = WardrobeScreen.new(sounds)
	add_child(_wardrobe)
	_wardrobe.dressed.connect(func(one: Characters.Character) -> void:
		_figures[one.id].dress()
		dressed.emit())
	_wardrobe.closed.connect(func() -> void: _open_since = Time.get_ticks_msec())
	hide()


func begin() -> void:
	_open_since = Time.get_ticks_msec()
	_shown = Characters.current()
	for id: StringName in _figures:
		_figures[id].dress()
	_wardrobe.hide()
	show()
	_refresh()


## The phone's back button: first out of the wardrobe.
func go_back() -> void:
	if _wardrobe.visible:
		_wardrobe.close()
	else:
		close()


func close() -> void:
	_wardrobe.hide()
	hide()
	closed.emit()


func _tap(one: Characters.Character) -> void:
	if _is_too_soon():
		return
	_shown = one
	_sounds.play(&"item", 1.2)
	_refresh()


func _buy() -> void:
	if not Characters.buy(_shown):
		_sounds.play(&"block")
		return
	_sounds.play(&"coin")
	_sounds.play(&"evolve")
	_sounds.buzz(60)
	changed.emit()
	_refresh()
	var figure := _figures[_shown.id]
	figure.light_up(0.0)
	figure.pivot_offset = figure.size / 2.0
	var show_up := create_tween()
	show_up.tween_method(figure.light_up, 0.0, 1.0, 0.5)
	show_up.parallel().tween_property(figure, "scale", Vector2.ONE, 0.5).from(Vector2.ONE * 1.3) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _choose() -> void:
	Characters.choose(_shown)
	_leave()


func _try_out() -> void:
	Characters.try_out(_shown)
	_leave()


func _leave() -> void:
	_sounds.play(&"choose")
	_sounds.buzz(25)
	chosen.emit()
	close()


func _is_too_soon() -> bool:
	return Time.get_ticks_msec() - _open_since < GUARD_SECONDS * 1000.0


func _refresh() -> void:
	_purse.show_gold(Memory.gold)
	for one: Characters.Character in Characters.all:
		_figures[one.id].light_up(1.0 if Characters.has(one) else 0.0)
		var fill := Color("20324a") if one == Characters.current() else Color("1d2230")
		var edge := Color.WHITE if one == _shown else LevelCard.GOLD if Characters.can_buy(one) \
				else Color("6c9ad8") if one == Characters.current() else Color("3a4152")
		for state: String in ["normal", "hover", "pressed"]:
			_tiles[one.id].add_theme_stylebox_override(state, LevelCard.make_box(fill, edge))
	_fill_card()


func _fill_card() -> void:
	for old: Node in _lines.get_children():
		_lines.remove_child(old)
		old.queue_free()
	var one := _shown
	var has_come := Characters.has_come(one)
	_lines.add_child(LevelCard.make_line(one.name if has_come or one.weapon == &"" else "???", 48, Color.WHITE))
	if one.is_coming:
		_lines.add_child(LevelCard.make_line("Has been seen in the forest. Coming soon!", 32, TEXT))
	else:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		for weapon: StringName in one.weapons():
			row.add_child(LevelCard.make_icon(weapon, 64.0))
		var names := " and the ".join(one.weapons().map(_name_of))
		var starts := LevelCard.make_line("Starts with the %s%s" % [names, ", level %d" % one.level if one.level > 1 else ""], 32, TEXT)
		starts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		starts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(starts)
		_lines.add_child(row)
		_lines.add_child(LevelCard.make_line(one.text, 32, Color("9acd5a")))
	if Characters.has(one):
		var best: Night = Memory.bests.get(one.id)
		_lines.add_child(LevelCard.make_line("Best night %s" % Night.clock(best.seconds) if best != null else "No night yet", 32, GREY))
	elif not has_come:
		for goal: Goals.Goal in Goals.all:
			if goal.character == one.id:
				_lines.add_child(LevelCard.make_line("Comes when you do this:", 28, GREY))
				_lines.add_child(GoalLine.new(goal, 32))
	var room := Control.new()
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lines.add_child(room)
	if Characters.has(one):
		_lines.add_child(_make_button("Hats and colours", 38, false, func() -> void:
			_sounds.play(&"card")
			_wardrobe.begin(one)))
		if one == Characters.current():
			var word := LevelCard.make_line("Plays now", 40, Color("6c9ad8"))
			word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_lines.add_child(word)
		else:
			_lines.add_child(_make_button("Choose", 48, true, _choose))
	elif has_come:
		var can_buy := Characters.can_buy(one)
		var price := Purse.new(40)
		price.alignment = BoxContainer.ALIGNMENT_CENTER
		price.show_gold(one.price)
		price.tint(LevelCard.GOLD if can_buy else TOO_MUCH)
		_lines.add_child(price)
		_lines.add_child(_make_button("Buy" if can_buy else "Not enough gold", 48 if can_buy else 34, can_buy, _buy))
	elif Settings.tests and not one.is_coming:
		_lines.add_child(_make_button("Try (test)", 34, false, _try_out))


func _name_of(weapon: StringName) -> String:
	return WeaponKind.find(WeaponKind.load_all(), weapon).name


func _make_tile(one: Characters.Character) -> Button:
	var tile := Button.new()
	tile.focus_mode = Control.FOCUS_NONE
	tile.custom_minimum_size = TILE
	tile.pressed.connect(_tap.bind(one))
	var figure := Figure.new(one.id, FIGURE, false)
	figure.size = FIGURE
	figure.position = (TILE - FIGURE) / 2.0
	tile.add_child(figure)
	_tiles[one.id] = tile
	_figures[one.id] = figure
	return tile


func _make_button(text: String, font_size: int, is_golden: bool, answer: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 92.0
	button.add_theme_font_size_override("font_size", font_size)
	if is_golden:
		for state: String in ["normal", "hover"]:
			button.add_theme_stylebox_override(state, LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD))
	button.pressed.connect(func() -> void: answer.call_deferred())  # not while it is still being tapped
	return button
