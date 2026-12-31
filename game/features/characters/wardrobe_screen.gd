class_name WardrobeScreen
extends ColorRect
## Hats and colours of one character. A tap puts one on at once if it is yours; otherwise they only try it on here, and
## the button under it buys it for golden petals. In the village there is a shop with other hats, and nothing else.

signal dressed(one: Characters.Character)
signal closed

const SIDE := 36.0
const GAP := 14.0
const FIGURE := Vector2(300.0, 270.0)
const ROOMY := 8  # hats, with "no hat"; more of them get smaller tiles
const SMALL_TILE := Vector2(118.0, 96.0)
const HAT_TILE := Vector2(151.0, 122.0)
const COLOUR_TILE := Vector2(151.0, 136.0)
const HOP := 16.0
const PETAL_PINK := GoalsScreen.PINK

var _sounds: Sounds
var _open_since: int = 0
var _is_shop: bool = false
var _who: Characters.Character
var _tried := Wardrobe.Outfit.new()
var _last: Wardrobe.Look  # what was tapped last; null: nothing special
var _title: Label
var _purse := Purse.new(44, Purse.PETAL)
var _stage := Control.new()
var _figure: Figure
var _rows: Array[GridContainer] = []
var _under := VBoxContainer.new()
var _seconds: float = 0.0


func _init(sounds: Sounds) -> void:
	_sounds = sounds
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = CharactersScreen.DARK
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var all := VBoxContainer.new()
	all.set_anchors_preset(Control.PRESET_FULL_RECT)
	all.offset_left = SIDE
	all.offset_right = -SIDE
	all.offset_top = 34.0
	all.offset_bottom = -40.0
	all.add_theme_constant_override("separation", 14)
	add_child(all)
	_title = LevelCard.make_line("", 56, Color.WHITE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	all.add_child(_title)
	_purse.alignment = BoxContainer.ALIGNMENT_CENTER
	_purse.tint(PETAL_PINK)
	all.add_child(_purse)
	_stage.custom_minimum_size.y = FIGURE.y + HOP
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(_stage)
	for number: int in 2:
		var grid := GridContainer.new()
		grid.columns = 4
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		for way: String in ["h_separation", "v_separation"]:
			grid.add_theme_constant_override(way, int(GAP))
		_rows.append(grid)
		all.add_child(grid)
	_under.custom_minimum_size.y = 150.0
	_under.alignment = BoxContainer.ALIGNMENT_CENTER
	_under.add_theme_constant_override("separation", 8)
	all.add_child(_under)
	var done := _make_button("Done", 40, false, close)
	done.custom_minimum_size.y = CharactersScreen.DONE_HEIGHT
	all.add_child(done)
	hide()


## The hats that are only for sale in the village.
func begin_shop(one: Characters.Character) -> void:
	begin(one, true)


func begin(one: Characters.Character, is_shop: bool = false) -> void:
	_is_shop = is_shop
	_who = one
	_tried = Wardrobe.worn_by(one)
	_last = null
	_title.text = "Hat shop" if is_shop else one.name
	if _figure != null:
		_figure.queue_free()
	_figure = Figure.new(one.id, FIGURE, true)
	_figure.size = FIGURE
	_stage.add_child(_figure)
	_open_since = Time.get_ticks_msec()
	show()
	_refresh()


## Also the phone's back button.
func close() -> void:
	hide()
	closed.emit()


func _process(delta: float) -> void:
	if not visible or _figure == null:
		return
	_seconds += delta
	var up := _who.hover(_seconds) * 60.0 if _who.floats else absf(sin(_seconds * 4.5)) * HOP
	_figure.position = Vector2((_stage.size.x - FIGURE.x) / 2.0, (_stage.size.y - FIGURE.y) * (0.6 if _is_shop else 1.0) - up)


func _is_too_soon() -> bool:
	return Time.get_ticks_msec() - _open_since < CharactersScreen.GUARD_SECONDS * 1000.0


## look: null is without, or their own colour.
func _tap(look: Wardrobe.Look, is_hat: bool) -> void:
	if _is_too_soon():
		return
	_sounds.play(&"item", 1.2)
	if is_hat:
		_tried.hat = look.id if look != null else &""
	else:
		_tried.colour = look.id if look != null else &""
	_last = look
	_wear_what_is_mine()
	_refresh()


## What isn't bought is only tried on.
func _wear_what_is_mine() -> void:
	var worn := Wardrobe.worn_by(_who)
	var wanted := Wardrobe.Outfit.new(worn.hat, worn.colour)
	if _tried.hat == &"" or Wardrobe.has(Wardrobe.hat(_tried.hat)):
		wanted.hat = _tried.hat
	if _tried.colour == &"" or Wardrobe.has(Wardrobe.colour(_who, _tried.colour)):
		wanted.colour = _tried.colour
	if wanted.hat != worn.hat or wanted.colour != worn.colour:
		Wardrobe.wear(_who, wanted)
		dressed.emit(_who)


func _buy() -> void:
	if _last == null or not Wardrobe.buy(_last):
		_sounds.play(&"block")
		return
	_sounds.play(&"coin")
	_sounds.play(&"evolve")
	_sounds.buzz(60)
	_wear_what_is_mine()
	_last = null
	_refresh()
	_figure.pivot_offset = _figure.size / 2.0
	create_tween().tween_property(_figure, "scale", Vector2.ONE, 0.5).from(Vector2.ONE * 1.25) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _refresh() -> void:
	_purse.show_gold(Memory.petals)
	_figure.dress(_tried)
	for grid: GridContainer in _rows:
		_empty(grid)
	var hats := _hats()
	var tile := HAT_TILE if hats.size() < ROOMY else SMALL_TILE
	_rows[0].columns = 4 if hats.size() < ROOMY else 5
	_rows[0].add_child(_make_tile(null, true, tile))
	for look: Wardrobe.Look in hats:
		_rows[0].add_child(_make_tile(look, true, tile))
	_rows[1].visible = not _is_shop
	_rows[1].add_child(_make_tile(null, false, COLOUR_TILE))
	for look: Wardrobe.Look in Wardrobe.colours[_who.id]:
		_rows[1].add_child(_make_tile(look, false, COLOUR_TILE))
	_fill_under()


## Those from the village only show elsewhere once they are yours.
func _hats() -> Array[Wardrobe.Look]:
	return Wardrobe.hats.filter(func(look: Wardrobe.Look) -> bool:
		return look.is_from_village if _is_shop else not look.is_from_village or Wardrobe.has(look))


func _empty(box: Container) -> void:
	for old: Node in box.get_children():
		box.remove_child(old)
		old.queue_free()


func _fill_under() -> void:
	_empty(_under)
	if _last == null or Wardrobe.has(_last):
		var word := LevelCard.make_line(_last.name if _last != null else "Only here in the village!" if _is_shop else "Only for looks: tap to try", 34, CharactersScreen.TEXT)
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_under.add_child(word)
		return
	var can_buy := Wardrobe.can_buy(_last)
	var missing := _last.price - Memory.petals
	var line := LevelCard.make_line(_last.name, 38, Color.WHITE)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_under.add_child(line)
	_under.add_child(_make_button("Buy for %d petals" % _last.price if can_buy else "%d more %s needed" % [missing, "petal" if missing == 1 else "petals"],
			40 if can_buy else 32, can_buy, _buy))


## With its price as long as it isn't yours.
func _make_tile(look: Wardrobe.Look, is_hat: bool, room: Vector2) -> Button:
	var id := look.id if look != null else &""
	var tile := Button.new()
	tile.focus_mode = Control.FOCUS_NONE
	tile.custom_minimum_size = room
	var is_on := id == (_tried.hat if is_hat else _tried.colour)
	for state: String in ["normal", "hover", "pressed"]:
		tile.add_theme_stylebox_override(state, LevelCard.make_box(Color("20324a") if is_on else Color("1d2230"), Color.WHITE if is_on else Color("3a4152")))
	tile.pressed.connect(func() -> void: _tap.call_deferred(look, is_hat))  # it makes new tiles
	var is_mine := look == null or Wardrobe.has(look)
	var high := room.y - (24.0 if is_mine else 50.0)
	if is_hat and look == null:
		var word := LevelCard.make_line("No hat", 26, CharactersScreen.TEXT)
		word.set_anchors_preset(Control.PRESET_FULL_RECT)
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		word.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(word)
		return tile
	var picture := ShopScreen.make_picture(_who.picture, Vector2(room.x - 24.0, high))
	picture.texture = Dress.hat_picture(id) if is_hat else Dress.picture(_who, "", Wardrobe.Outfit.new(&"", id))
	picture.position = Vector2(12.0, 12.0)
	picture.size = picture.custom_minimum_size
	tile.add_child(picture)
	if not is_mine:
		var price := Purse.new(28, Purse.PETAL)
		price.add_theme_constant_override("separation", 6)
		price.alignment = BoxContainer.ALIGNMENT_CENTER
		price.show_gold(look.price)
		price.tint(PETAL_PINK if Wardrobe.can_buy(look) else CharactersScreen.GREY)
		price.position = Vector2(0.0, room.y - 40.0)
		price.size = Vector2(room.x, 30.0)
		tile.add_child(price)
	return tile


func _make_button(text: String, font_size: int, is_golden: bool, answer: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 86.0
	button.add_theme_font_size_override("font_size", font_size)
	if is_golden:
		for state: String in ["normal", "hover"]:
			button.add_theme_stylebox_override(state, LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD))
	button.pressed.connect(func() -> void:
		if not _is_too_soon():
			answer.call_deferred())
	return button
