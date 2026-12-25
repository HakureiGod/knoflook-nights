class_name BookScreen
extends ColorRect
## The recipe book from close by. You turn its pages with a swipe, or a tap on the left or right side. It opens by
## itself at a new recipe, or where you left it.

signal closed

const GUARD_SECONDS := 0.3
const SIDE := 50.0
const TOP := 58.0
const DONE_HEIGHT := 96.0
const BELOW := 230.0  # room for the dots and the button
const DARK := Color("1c1712")
const COVER_SECONDS := 0.45  # you see the cover first
const TURN_SECONDS := 0.9
const NEXT_SECONDS := 0.2  # for each page more
const LEAN := 0.7  # the bottom corner goes first when no finger holds it
const TAP := 24.0  # a finger that moves less than this is a tap
const ENOUGH := 0.18  # of a page: swiped further than this, it turns
const DOT := 12.0

var _sounds: Sounds
var _open_since: int = 0
var _book := Control.new()
var _dots := Control.new()
var _pages: Array[BookPage] = []
var _at: float = 0.0  # pages turned; between two whole numbers one is on its way
var _goal: int = 0  # the page it turns to
var _last_page: int = 1
var _turn: Tween
var _fold: PageFold
var _lean: float = LEAN
var _is_held: bool = false
var _held_from: float = 0.0  # where the finger came down
var _held_at: float = 0.0  # and what was turned then
var _seconds: float = 0.0


func _init(sounds: Sounds) -> void:
	_sounds = sounds
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = DARK
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_book.set_anchors_preset(Control.PRESET_FULL_RECT)
	_book.offset_left = SIDE
	_book.offset_right = -SIDE
	_book.offset_top = TOP
	_book.offset_bottom = -BELOW
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.draw.connect(_draw_book)
	add_child(_book)
	_dots.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_dots.offset_top = -BELOW + 40.0
	_dots.offset_bottom = -40.0 - DONE_HEIGHT
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_dots)
	add_child(_dots)
	_fold = PageFold.new(_book)
	add_child(_fold)
	var done := Button.new()
	done.text = "Done"
	done.focus_mode = Control.FOCUS_NONE
	done.add_theme_font_size_override("font_size", 40)
	for state: String in ["normal", "hover"]:
		done.add_theme_stylebox_override(state, LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD))
	done.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	done.offset_left = 36.0
	done.offset_right = -36.0
	done.offset_top = -40.0 - DONE_HEIGHT
	done.offset_bottom = -40.0
	done.pressed.connect(func() -> void:
		if Time.get_ticks_msec() - _open_since >= GUARD_SECONDS * 1000.0:
			close())
	add_child(done)
	hide()


func begin() -> void:
	_open_since = Time.get_ticks_msec()
	_is_held = false
	_fold.stop()
	for old: BookPage in _pages:
		_book.remove_child(old)
		old.queue_free()
	_pages.clear()
	_pages.append(BookPage.new())
	for recipe: WeaponKind in Recipes.all:
		_pages.append(BookPage.new(recipe))
	for number: int in range(_pages.size() - 1, -1, -1):  # the first on top
		_book.add_child(_pages[number])
	var first := _page_to_open()
	Memory.look_at_recipes()
	_book.queue_redraw()
	_show_at(0.0)
	show()
	if first > 0:
		_turn_to(first, COVER_SECONDS)


## Also the phone's back button.
func close() -> void:
	_last_page = maxi(1, roundi(_at))
	_stop_turning()
	_fold.stop()
	hide()
	closed.emit()


## The first new recipe. When the last one made the book full, its golden cover.
func _page_to_open() -> int:
	if Memory.recipes.size() <= Memory.read_recipes:
		return _last_page
	if Recipes.is_full():
		return 0
	var new := Memory.recipes[Memory.read_recipes]
	for number: int in Recipes.all.size():
		if Recipes.all[number].id == new:
			return number + 1
	return _last_page


func _process(delta: float) -> void:
	if not visible:
		return
	_seconds += delta
	for page: BookPage in _pages:
		if page.visible:
			page.move(_seconds)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			if _turn != null and _turn.is_running():
				_show_at(_goal)  # so you can leaf through it quickly
			_stop_turning()
			_is_held = true
			_held_from = button.position.x
			_held_at = roundf(_at)
			_lean = clampf((button.position.y - _book.position.y) / _book.size.y * 2.0 - 1.0, -1.0, 1.0)
		elif _is_held:
			_is_held = false
			_let_go(button.position.x)
	elif event is InputEventMouseMotion and _is_held:
		_show_at(_held_at + _pages_moved((event as InputEventMouseMotion).position.x))


## The finger left the page: it falls to one side.
func _let_go(x: float) -> void:
	var page := roundi(_held_at)
	if absf(x - _held_from) < TAP:
		page += 1 if x > size.x / 2.0 else -1
	else:
		var moved := _pages_moved(x)
		if absf(moved) > ENOUGH:
			page += int(signf(moved))
	page = clampi(page, 0, _pages.size() - 1)
	if page != roundi(_held_at):
		_sounds.play(&"card", 0.8)
	_turn_to(page)


## At most one page at a time.
func _pages_moved(x: float) -> float:
	return clampf((_held_from - x) / (_book.size.x * 1.2), -1.0, 1.0)


func _turn_to(page: int, wait: float = 0.0) -> void:
	_stop_turning()
	_goal = page
	_turn = create_tween()
	if wait > 0.0:
		_turn.tween_interval(wait)
		_turn.tween_callback(_sounds.play.bind(&"card", 0.8))
	var pages := absf(page - _at)
	var seconds := TURN_SECONDS * minf(1.0, 0.3 + pages) + NEXT_SECONDS * maxf(0.0, pages - 1.0)
	_turn.tween_method(_show_at, _at, float(page), seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _stop_turning() -> void:
	if _turn != null:
		_turn.kill()
		_turn = null


## The page on its way bends in 3D, over the next one, which lies in its shadow.
func _show_at(turned: float) -> void:
	_at = clampf(turned, 0.0, maxf(0.0, _pages.size() - 1.0))
	for number: int in _pages.size():
		var part := clampf(_at - number, 0.0, 1.0)
		var page := _pages[number]
		page.visible = part < 1.0 and number <= ceili(_at)
		var light := 1.0 - 0.2 * maxf(0.0, number - _at)
		page.modulate = Color(light, light, light)
	var turning := _at - floorf(_at)
	if turning > 0.001 and turning < 0.999:
		_fold.show_turning(_pages[floori(_at)], turning, _lean)
	else:
		_fold.stop()
	_sort_pages()
	_book.queue_redraw()
	_dots.queue_redraw()


## The first page on top, whatever came back from turning.
func _sort_pages() -> void:
	var place := 0
	for number: int in range(_pages.size() - 1, -1, -1):
		if _pages[number].get_parent() == _book:
			_book.move_child(_pages[number], place)
			place += 1


## What lies under the pages, and once the cover is open, a strip of the left side: the rest is outside the screen.
func _draw_book() -> void:
	var edge := BookPage.PIXEL * 3.0
	BookPage.draw_cover(_book, Rect2(Vector2.ZERO, _book.size).grow(edge), false)
	if _at < 0.999:
		return
	_book.draw_rect(Rect2(-SIDE, -edge, SIDE, _book.size.y + edge * 2.0), BookPage.GOLD if Recipes.is_full() else BookPage.LEATHER)
	for step: int in 4:  # darker toward the fold
		var x := -SIDE + step * SIDE / 4.0
		_book.draw_rect(Rect2(x, 0.0, SIDE / 4.0, _book.size.y), BookPage.PAPER.lerp(BookPage.PAPER_DARK, step / 3.0))


func _draw_dots() -> void:
	var apart := DOT * 2.6
	var from := _dots.size.x / 2.0 - apart * (_pages.size() - 1) / 2.0
	for number: int in _pages.size():
		var is_here := number == roundi(_at)
		var room := Vector2.ONE * (DOT * 1.5 if is_here else DOT)
		var colour := LevelCard.GOLD if is_here else Color("6b5238")
		_dots.draw_rect(Rect2(Vector2(from + apart * number, 20.0) - room / 2.0, room), colour)
	for way: int in [-1, 1]:  # arrows, while there is a page on that side
		if roundi(_at) + way < 0 or roundi(_at) + way >= _pages.size():
			continue
		var tip := Vector2(_dots.size.x / 2.0 + way * (_dots.size.x / 2.0 - 60.0), 20.0)
		for step: int in 4:
			_dots.draw_rect(Rect2(tip.x - way * step * 6.0 - 3.0, tip.y - 6.0 * step - 3.0, 6.0, 12.0 * step + 6.0), LevelCard.GOLD)
