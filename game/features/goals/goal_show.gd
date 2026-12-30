class_name GoalShow
extends TimedShow
## At the end of a night in which you reached goals. First those that gave gold, one after the other; then every new
## character, who steps out of the dark into the light and gets its colours. A tap skips.

const ROW_EVERY := 0.35  # seconds
const ROWS_STAY := 1.8
const STEP := 0.35  # it begins to walk
const LIGHT := 1.25  # it stands in the light
const COLOURS := 0.45  # and has its colours this much later
const CHARACTER_SECONDS := 4.6
const MOST_ROWS := 6
const PIXEL := 12.0
const SHINE := Color(1.0, 0.84, 0.35, 0.16)
const COMES := "is at your campfire!"
const COMES_FREE := "plays with you now!"
const COMES_LATER := "will join you soon!"

class Page:
	var from: float
	var ready: float  ## everything is there to read
	var to: float
	var goals: Array[Goals.Goal] = []  ## that gave gold
	var goal: Goals.Goal = null  ## that gave a character

var _pages: Array[Page] = []
var _shown: Page = null
var _lines := VBoxContainer.new()
var _figure: Figure


func _init(sounds: Sounds) -> void:
	super(sounds)
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.add_theme_constant_override("separation", 18)
	add_child(_lines)


func begin(goals: Array[Goals.Goal]) -> void:
	_pages.clear()
	_cues.clear()
	_shown = null
	var with_gold: Array[Goals.Goal] = goals.filter(func(goal: Goals.Goal) -> bool: return goal.character == &"")
	var at := 0.0
	if not with_gold.is_empty():
		var page := Page.new()
		page.goals = with_gold
		page.ready = at + 0.3 + ROW_EVERY * mini(with_gold.size(), MOST_ROWS)
		page.to = page.ready + ROWS_STAY
		_pages.append(page)
		for number: int in mini(with_gold.size(), MOST_ROWS):
			_add_cue(at + 0.3 + ROW_EVERY * number, &"coin", 1.0 + 0.08 * number, 20)
		at = page.to
	for goal: Goals.Goal in goals:
		if goal.character == &"":
			continue
		var page := Page.new()
		page.goal = goal
		page.from = at
		page.ready = at + LIGHT + COLOURS + 0.3
		page.to = at + CHARACTER_SECONDS
		_pages.append(page)
		_add_cue(at + STEP, &"land", 0.8, 10)
		_add_cue(at + STEP + 0.45, &"land", 0.9, 10)
		_add_cue(at + LIGHT, &"evolve", 1.0, 80)
		at = page.to
	_start()


func _end() -> float:
	return _pages.back().to if not _pages.is_empty() else 0.0


## First to where everything of this page is there, then to the next.
func _skip() -> void:
	var page := _page()
	var to := page.ready if _age < page.ready else page.to
	_cues = _cues.filter(func(cue: Dictionary) -> bool: return cue.at >= to)
	_age = maxf(_age, to)


func _page() -> Page:
	for page: Page in _pages:
		if _age < page.to:
			return page
	return _pages.back()


func _show_moment() -> void:
	color = Color(0.03, 0.03, 0.06, 1.0)
	var page := _page()
	if page != _shown:
		_shown = page
		_fill(page)
	var age := _age - page.from
	if page.goal == null:
		_lines.size = Vector2(minf(640.0, size.x - 60.0), 0.0)
		_lines.position = Vector2((size.x - _lines.size.x) / 2.0, size.y * 0.2)
		for number: int in _lines.get_child_count() - 1:
			var part := clampf((age - 0.3 - ROW_EVERY * minf(number, MOST_ROWS - 1.0)) / 0.18, 0.0, 1.0)
			var row: Control = _lines.get_child(number + 1)
			row.modulate.a = part
			row.pivot_offset = row.size / 2.0
			row.scale = Vector2.ONE * lerpf(1.25, 1.0, part)
		return
	var shown := clampf((age - LIGHT - COLOURS * 0.6) / 0.25, 0.0, 1.0)
	_lines.modulate.a = shown
	_lines.size = Vector2(minf(640.0, size.x - 60.0), 0.0)
	_lines.position = Vector2((size.x - _lines.size.x) / 2.0, size.y * 0.58 + 40.0 * (1.0 - ease(shown, 0.4)))
	_figure.light_up(clampf((age - LIGHT) / COLOURS, 0.0, 1.0))
	var walked := clampf((age - STEP) / (LIGHT - STEP), 0.0, 1.0)
	var hop := absf(sin(walked * PI * 2.0)) * 46.0
	var pop := 1.0 + 0.2 * maxf(0.0, 1.0 - absf(age - LIGHT - 0.1) / 0.2)
	_figure.pivot_offset = Vector2(_figure.size.x / 2.0, _figure.size.y)
	_figure.scale = Vector2.ONE * pop
	_figure.modulate.a = minf(1.0, age / 0.3)
	_figure.position = Vector2(size.x * lerpf(0.12, 0.5, walked) - _figure.size.x / 2.0, _floor() - _figure.size.y - hop)


func _floor() -> float:
	return size.y * 0.5


func _fill(page: Page) -> void:
	for old: Node in _lines.get_children():
		_lines.remove_child(old)
		old.queue_free()
	_lines.modulate.a = 1.0
	if _figure != null:
		_figure.queue_free()
		_figure = null
	if page.goal != null:
		var who := Characters.find(page.goal.character)
		var picture: Texture2D = Dress.picture(who)
		_figure = Figure.new(page.goal.character, picture.get_size() * PIXEL, false)
		_figure.size = picture.get_size() * PIXEL
		add_child(_figure)
		_lines.add_child(_centred(page.goal.name, 84, LevelCard.GOLD))
		_lines.add_child(_centred(COMES_LATER if who.is_coming else COMES_FREE if who.price == 0 else COMES, 44, Color.WHITE))
		if not who.is_coming and who.price > 0 and not Characters.has(who):
			_lines.add_child(_centred("Plays with you for %d gold" % who.price, 34, LevelCard.GOLD))
		for weapon: WeaponKind in WeaponKind.load_all():
			if weapon.unlocked_by == page.goal.id and weapon.id not in Memory.weapons:
				_lines.add_child(_centred("New on your cards: %s" % weapon.name, 34, Color("9acd5a")))
		_lines.add_child(_centred(page.goal.text, 32, Color("95a0bd")))
		return
	_lines.add_child(_centred("Goal reached!" if page.goals.size() == 1 else "Goals reached!", 60, LevelCard.GOLD))
	for goal: Goals.Goal in page.goals.slice(0, MOST_ROWS):
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 22)
		row.add_child(ShopScreen.make_picture(goal.icon, Vector2.ONE * 76.0))
		var text := LevelCard.make_line(goal.text, 34, Color.WHITE)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(text)
		row.add_child(GoalsScreen.make_reward(goal, true))
		_lines.add_child(row)
		for weapon: WeaponKind in WeaponKind.load_all():
			if weapon.unlocked_by == goal.id and weapon.id not in Memory.weapons:
				_lines.add_child(_centred("New on your cards: %s" % weapon.name, 34, Color("9acd5a")))
	if page.goals.size() > MOST_ROWS:
		_lines.add_child(_centred("and %d more" % (page.goals.size() - MOST_ROWS), 32, Color("95a0bd")))


## The light it steps into.
func _draw_stage() -> void:
	var page := _page()
	if page.goal == null:
		return
	var age := _age - page.from
	var middle := Vector2(size.x / 2.0, _floor() - 130.0)
	var lit := clampf((age - LIGHT) / 0.3, 0.0, 1.0)
	_draw_rays(middle, 1100.0 * lit, SHINE)
	var glow := 0.07 + 0.1 * lit
	for step: int in 3:
		var wide := 210.0 - 50.0 * step
		_stage.draw_colored_polygon([Vector2(middle.x - 40.0, 0.0), Vector2(middle.x + 40.0, 0.0),
			Vector2(middle.x + wide, _floor() + 10.0), Vector2(middle.x - wide, _floor() + 10.0)], Color(1.0, 0.9, 0.6, glow))


func _centred(text: String, font_size: int, colour: Color) -> Label:
	var line := LevelCard.make_line(text, font_size, colour)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line
