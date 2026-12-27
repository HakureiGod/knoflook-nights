class_name DailyScreen
extends ColorRect
## Today's run on a card: where, who you play as, the special rule, what it gives and your best score today.

signal wants_to_run
signal closed

const GUARD_SECONDS := 0.3
const SIDE := 36.0
const TOP := 150.0
const DONE_HEIGHT := 96.0
const DARK := Color("1b1624")
const GREY := Color("a29cb8")
const PAPER := Color("2a2338")
const EDGE := Color("5d5080")

var _sounds: Sounds
var _open_since: int = 0
var _left: Label
var _scroll := ScrollContainer.new()
var _list := VBoxContainer.new()


func _init(sounds: Sounds) -> void:
	_sounds = sounds
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = DARK
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var head := VBoxContainer.new()
	head.set_anchors_preset(Control.PRESET_TOP_WIDE)
	head.offset_top = 24.0
	head.add_theme_constant_override("separation", 0)
	head.add_child(_centred("Daily run", 60, Color.WHITE))
	_left = _centred("", 30, GREY)
	head.add_child(_left)
	add_child(head)
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_left = SIDE
	_scroll.offset_right = -SIDE
	_scroll.offset_top = TOP
	_scroll.offset_bottom = -40.0 - DONE_HEIGHT - 20.0
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(_scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override("separation", 14)
	_scroll.add_child(_list)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_left = SIDE
	row.offset_right = -SIDE
	row.offset_top = -40.0 - DONE_HEIGHT
	row.offset_bottom = -40.0
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	row.add_child(_make_button("Back", PAPER, EDGE, 1.0, close))
	row.add_child(_make_button("Play", Color(0.3, 0.24, 0.1), LevelCard.GOLD, 2.0, func() -> void: wants_to_run.emit()))
	hide()


func begin() -> void:
	_open_since = Time.get_ticks_msec()
	DailyRun.look()
	_fill(DailyRun.today())
	_scroll.scroll_vertical = 0
	show()


## Also the phone's back button.
func close() -> void:
	hide()
	closed.emit()


func _fill(plan: DailyRun.Plan) -> void:
	_left.text = Daily.time_left().replace("New ones", "The next one")
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	var kinds := EnemyKind.load_all()
	var last := kinds[EnemyKind.find(kinds, DailyRun.boss_of(plan.place))]
	_add_card("enemies/" + last.last_picture(), Places.find(plan.place).name, "5 minutes, and then %s comes" % _with_the(last.name))
	var who := Characters.find(plan.hero)
	var weapon := WeaponKind.find(WeaponKind.load_all(), who.weapon)
	_add_card(who.picture, "Play as %s" % _with_the(who.name), who.text, weapon)
	_add_card(plan.rule.icon, plan.rule.name, plan.rule.text, null, true)
	_add_reward()
	_list.add_child(_centred("You score for every enemy, and more for a quick boss fight. Your garlic plant doesn't help here.", 26, GREY))


static func _with_the(called: String) -> String:
	return called if called in ["Nora", "Garlic Kid", "Echowing", "Grumblewart"] else "the " + called


func _add_card(picture: String, title: String, text: String, weapon: WeaponKind = null, is_rule: bool = false) -> void:
	var row := _add_row(LevelCard.GOLD if is_rule else EDGE)
	row.add_child(ShopScreen.make_picture(picture, Vector2.ONE * 112.0))
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 2)
	words.add_child(LevelCard.make_line(title, 38, LevelCard.GOLD if is_rule else Color.WHITE))
	words.add_child(LevelCard.make_line(text, 28, Color("cfc8e0")))
	if weapon != null:
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override("separation", 12)
		line.add_child(LevelCard.make_icon(weapon.id, 44.0))
		var called := LevelCard.make_line("Starts with %s" % weapon.name, 28, Color.WHITE)
		called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		called.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(called)
		words.add_child(line)
	row.add_child(words)


func _add_reward() -> void:
	var is_done := DailyRun.is_done_today()
	var row := _add_row(GoalsScreen.DONE_EDGE if is_done else EDGE, GoalsScreen.DONE_PAPER if is_done else PAPER)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 2)
	words.add_child(LevelCard.make_line("Finished today!" if is_done else "Beat the boss", 34, Color.WHITE))
	var best := DailyRun.best_today()
	words.add_child(LevelCard.make_line("Best score today: %s" % Purse.with_commas(best) if best > 0 else "The first time each day gives", 28, Color("cfc8e0")))
	row.add_child(words)
	for part: Array in [[Purse.COIN, DailyRun.gold(), LevelCard.GOLD], [Purse.PETAL, DailyRun.petals(), GoalsScreen.PINK]]:
		var purse := Purse.new(40, part[0])
		purse.show_gold(part[1])
		purse.tint(part[2])
		purse.modulate.a = 0.4 if is_done else 1.0
		row.add_child(purse)


func _add_row(edge: Color, fill: Color = PAPER) -> HBoxContainer:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS  # so a finger on it can move the list
	var box := LevelCard.make_box(fill, edge)
	box.set_content_margin_all(20.0)
	card.add_theme_stylebox_override("panel", box)
	_list.add_child(card)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 22)
	card.add_child(row)
	return row


func _make_button(text: String, fill: Color, edge: Color, wide: float, answer: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_stretch_ratio = wide
	button.add_theme_font_size_override("font_size", 44)
	for state: String in ["normal", "hover"]:
		button.add_theme_stylebox_override(state, LevelCard.make_box(fill, edge))
	button.pressed.connect(func() -> void:
		if Time.get_ticks_msec() - _open_since >= GUARD_SECONDS * 1000.0:
			answer.call())
	return button


func _centred(text: String, font_size: int, colour: Color) -> Label:
	var line := LevelCard.make_line(text, font_size, colour)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return line
