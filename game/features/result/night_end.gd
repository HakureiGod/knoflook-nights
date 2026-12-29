class_name NightEnd
extends ColorRect
## The end of a night: a moment of slow motion, then the result, which counts up, with one big button to play
## again. A tap anywhere skips the counting.

signal again
signal left

const HELD_OUT := "You held out for"
const REACHED_DAWN := "You reached dawn!"
const FELL_AFTER_DAWN := "You reached dawn\nand held out for"
const HARD_NIGHT := "Hard night!\n"
const STOPPED := "You stopped after"
const RUN_WON := "Daily run finished!"
const RUN_LOST := "Daily run"
const RUSH_WON := "All bosses beaten!"
const RUSH_LOST := "Boss rush\nYou beat"
const SLOW := 0.25
const FALL_SECONDS := 0.8  # from dying to the result
const FADE_SECONDS := 0.2
const DIM := 0.94
const GUARD_SECONDS := 0.35  # you are still steering: a tap only counts after this
const SHORT := 1400.0  # a phone this high
const TIME_SECONDS := 0.7
const NUMBER_SECONDS := 0.3
const BARS_SECONDS := 0.6
const ICON_SIZE := 58.0
const CHARM_SIZE := 58.0
const GREY := Color("9aa7b8")

var sounds: Sounds
var waits_for_place: bool = false  ## set it before begin()

var _show: Tween
var _count: Tween
var _open_since: int = 0
var _is_hurried: bool = false
var _night: Night
var _run: DailyRun.Result = null
var _rush: BossRush.Result = null
var _saved_before: int = 0
var _saved_after: int = 0
var _goals: Array[Goals.Goal] = []  # reached tonight
var _goal_show: GoalShow

@onready var _time: Label = %Time
@onready var _best_time: Label = %BestTime
@onready var _numbers: GridContainer = %Numbers
@onready var _weapons: VBoxContainer = %Weapons
@onready var _charms: HBoxContainer = %Charms


func _ready() -> void:
	%Version.text = GameVersion.text()  # so a picture of the result tells which game it was
	%AgainButton.pressed.connect(_leave.bind(again))
	%LeaveButton.pressed.connect(_leave.bind(left))


## Another scene must never start slowed down or standing still.
func _exit_tree() -> void:
	stop()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _is_past_guard():
		hurry()


## All the gold you have, before and after this night. Call it before begin().
func use_gold(before: int, after: int) -> void:
	_saved_before = before
	_saved_after = after


## The score of a daily run, or null. Call it before begin().
func use_run(run: DailyRun.Result) -> void:
	_run = run


## How a boss rush went, or null. Call it before begin().
func use_rush(rush: BossRush.Result) -> void:
	_rush = rush


## What was reached tonight. Call it before begin().
func use_goals(goals: Array[Goals.Goal]) -> void:
	_goals = goals


## Your place in the list of all players. It comes later, or never without internet; begin() keeps room for it when
## waits_for_place is on.
func show_place(place: int, is_today: bool) -> void:
	if not is_on() or not waits_for_place:
		return
	%Place.text = "You're %s %s!" % [Ranks.ordinal(place), "today" if is_today else "this week"]
	%Place.modulate.a = 0.0
	create_tween().set_ignore_time_scale(true).tween_property(%Place, "modulate:a", 1.0, 0.3)


## best: the best night before this one, if any. counts: whether this night can become the best.
## title: above the time. wait: the seconds of slow motion before it.
func begin(night: Night, best: Night, counts: bool, build: Build, tally: Tally, title: String = HELD_OUT,
		wait: float = FALL_SECONDS) -> void:
	_night = night
	if _run != null and title != RUN_WON:
		title = RUN_LOST + "\nYour score"
	if _rush != null:
		title = RUSH_WON if _rush.is_finished else RUSH_LOST
	%Title.text = HARD_NIGHT + title if night.is_hard else title
	var is_short := size.y < SHORT  # then the top is smaller, or it wouldn't fit
	%Title.add_theme_font_size_override("font_size", 40 if is_short else 48)
	_time.add_theme_font_size_override("font_size", 80 if is_short else 116)
	_best_time.add_theme_font_size_override("font_size", 36 if is_short else 44)
	%AgainButton.custom_minimum_size.y = 108.0 if is_short else 140.0
	%Place.visible = waits_for_place
	%Place.text = " "
	_is_hurried = false
	_fill(night, best, counts, build, tally)
	Engine.time_scale = SLOW if wait > 0.0 else 1.0
	_show = create_tween().set_ignore_time_scale(true)
	_show.tween_interval(wait)
	_show.tween_callback(_open)
	_show.tween_property(self, "color:a", DIM, FADE_SECONDS)


## Back to a running game.
func stop() -> void:
	for tween: Tween in [_show, _count]:
		if tween != null:
			tween.kill()
	Engine.time_scale = 1.0
	if _goal_show != null:
		_goal_show.stop()
	if visible:
		hide()
		get_tree().paused = false


## From the slow motion until the hero leaves.
func is_on() -> bool:
	return visible or (_show != null and _show.is_running())


## Everything at its end at once.
func hurry() -> void:
	if _count != null and _count.is_running():
		_is_hurried = true
		_count.custom_step(60.0)


## Builds the whole screen at its start, and the counting that follows.
func _fill(night: Night, best: Night, counts: bool, build: Build, tally: Tally) -> void:
	if _count != null:
		_count.kill()
	_count = create_tween().set_ignore_time_scale(true)
	_count.pause()
	_count.tween_interval(FADE_SECONDS)
	_time.text = Night.clock(0.0)
	var show_big := func(number: float) -> void: _time.text = Night.clock(number)
	if _run != null:  # there the score is what it's about
		_time.text = "0"
		show_big = func(number: float) -> void: _time.text = Purse.with_commas(roundi(number))
	elif _rush != null and not _rush.is_finished:
		show_big = func(_number: float) -> void: _time.text = "%d of %d" % [_rush.beaten, _rush.total]
		show_big.call(0.0)
	_count.tween_method(show_big, 0.0, night.seconds if _run == null else float(_run.score), TIME_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _run != null or _rush != null:
		best = null
	var is_best := counts and BossRush.is_record(_rush) if _rush != null else counts and night.beats(best) if _run == null else counts and _run.score > _run.best
	_best_time.modulate.a = 0.0
	if not counts:
		_best_time.text = "Test night: doesn't count"
	elif _run != null:
		_best_time.text = "Best score today!" if is_best else "Best score today: %s" % Purse.with_commas(_run.best)
	elif _rush != null:
		_best_time.text = "New best time!" if is_best else "Best time: %s" % Night.clock(_rush.best) if _rush.best > 0.0 else ""
	elif best == null:
		_best_time.text = "Your first night!"
	else:
		_best_time.text = "New best!" if is_best else "Best %s" % Night.clock(best.seconds)
	_best_time.add_theme_color_override("font_color", LevelCard.GOLD if is_best else GREY)
	_best_time.scale = Vector2.ONE * (1.6 if is_best else 1.0)
	_count.tween_callback(func() -> void:
		_best_time.pivot_offset = _best_time.size / 2.0
		_play(&"level_up" if is_best else &"item", 1.0))
	_count.tween_property(_best_time, "modulate:a", 1.0, 0.1)
	_count.parallel().tween_property(_best_time, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_clear(_numbers)
	if best != null:
		for word: String in ["", "Tonight", "Best"]:
			_add_cell(word, 28, GREY, word != "")
	_numbers.columns = 2 if best == null else 3
	if _run != null:
		_add_cell("Time", 36, GREY, false)
		_add_cell(Night.clock(night.seconds), 40, Color.WHITE, true)
		if _run.is_finished:
			_add_number("Quick boss", _run.bonus, -1, 1.05)
	if _rush != null and not _rush.is_finished:
		_add_cell("Time", 36, GREY, false)
		_add_cell(Night.clock(night.seconds), 40, Color.WHITE, true)
	_add_number("Level", night.level, best.level if best != null else -1, 1.1)
	if _rush == null:
		_add_number("Killed", night.killed, best.killed if best != null else -1, 1.2)
	_add_number("Gold", night.gold, best.gold if best != null else -1, 1.3)
	if _run != null and _run.gold > 0:
		_add_number("Reward", _run.gold, -1, 1.35)
		_add_number("Golden petals", _run.petals, -1, 1.4)
	if _rush != null and _rush.petals > 0:
		_add_number("Golden petals", _rush.petals, -1, 1.4)
	_add_saved(best != null)
	_fill_weapons(build, tally)
	Carried.fill(_charms, build.charm_ids().filter(func(id: StringName) -> bool: return id != Finds.GRAVE_CANDLE), build, CHARM_SIZE)
	_charms.visible = _charms.get_child_count() > 0


func _add_number(word: String, number: int, best: int, pitch: float) -> void:
	_add_cell(word, 36, GREY, false)
	var cell := _add_cell("0", 40, Color.WHITE, true)
	if best >= 0:
		_add_cell(str(best), 36, GREY, true)
	_count.tween_method(func(part: float) -> void: cell.text = str(roundi(number * part)), 0.0, 1.0, NUMBER_SECONDS)
	_count.tween_callback(_play.bind(&"item", pitch))


## The last line: all your gold together, which takes in tonight's.
func _add_saved(has_best: bool) -> void:
	_add_cell("All gold", 36, LevelCard.GOLD, false)
	var purse := Purse.new(40)
	purse.alignment = BoxContainer.ALIGNMENT_END
	purse.show_gold(_saved_before)
	_numbers.add_child(purse)
	if has_best:
		_add_cell("", 36, GREY, true)
	if _saved_after > _saved_before:
		_count.tween_method(func(gold: int) -> void: purse.show_gold(gold), _saved_before, _saved_after, NUMBER_SECONDS)
		_count.tween_callback(_play.bind(&"coin", 1.0))


func _add_cell(text: String, font_size: int, colour: Color, is_number: bool) -> Label:
	var cell := LevelCard.make_line(text, font_size, colour)
	cell.autowrap_mode = TextServer.AUTOWRAP_OFF
	cell.custom_minimum_size.x = 170.0
	if is_number:
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_numbers.add_child(cell)
	return cell


func _fill_weapons(build: Build, tally: Tally) -> void:
	_clear(_weapons)
	var rows := tally.rows(build)
	var most := 1
	for row: Tally.Row in rows:
		most = maxi(most, row.damage)
	var is_first := true
	for row: Tally.Row in rows:
		var bar := DamageBar.new(row, build, float(row.damage) / most, ICON_SIZE)
		_weapons.add_child(bar)
		var tweener := (_count if is_first else _count.parallel()).tween_method(bar.show_part, 0.0, 1.0, BARS_SECONDS)
		tweener.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		is_first = false
	_count.tween_callback(_play.bind(&"thud", 1.3))


func _clear(list: Container) -> void:
	for old: Node in list.get_children():
		list.remove_child(old)
		old.queue_free()


func _play(sound: StringName, pitch: float) -> void:
	if sounds != null and (not _is_hurried or sound == &"level_up"):
		sounds.play(sound, pitch)


func _open() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = true
	color.a = 0.0
	_open_since = Time.get_ticks_msec()
	show()
	if _goals.is_empty() or sounds == null:
		_count.play()
		return
	if _goal_show == null:
		_goal_show = GoalShow.new(sounds)
		add_child(_goal_show)
		_goal_show.finished.connect(func() -> void:
			_open_since = Time.get_ticks_msec()
			_count.play())
	_goal_show.begin(_goals)


func _is_past_guard() -> bool:
	return visible and Time.get_ticks_msec() - _open_since >= GUARD_SECONDS * 1000.0


func _leave(way: Signal) -> void:
	if not _is_past_guard():
		return
	stop()
	way.emit()
