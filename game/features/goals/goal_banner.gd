class_name GoalBanner
extends Panel
## Slides in at the top when you reach a goal or find a recipe, while the night goes on. More than one: one after the other.

const WIDE := 640.0
const HIGH := 132.0
const FROM_TOP := 0.262  # of the screen: under the clock and the small map
const IN_SECONDS := 0.3
const STAYS := 2.6
const OUT_SECONDS := 0.25

var _sounds: Sounds
var _waiting: Array[Goals.Goal] = []
var _row := HBoxContainer.new()
var _show: Tween


func _init(sounds: Sounds) -> void:
	_sounds = sounds
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", LevelCard.make_box(Color(0.2, 0.16, 0.08, 0.94), LevelCard.GOLD))
	_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	_row.offset_left = 22.0
	_row.offset_right = -26.0
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", 20)
	add_child(_row)
	hide()


func tell(goals: Array[Goals.Goal]) -> void:
	_waiting.append_array(goals)
	if not visible:
		_next()


func tell_recipe(recipe: WeaponKind) -> void:
	var news := Goals.Goal.new()
	news.heading = "New recipe!"
	news.text = recipe.name
	news.icon = "icons/" + recipe.id
	news.gold = Recipes.GOLD
	tell([news] as Array[Goals.Goal])


func stop() -> void:
	_waiting.clear()
	if _show != null:
		_show.kill()
	hide()


func _next() -> void:
	if _waiting.is_empty():
		hide()
		return
	_fill(_waiting.pop_front())
	size = Vector2(WIDE, HIGH)
	var room := get_parent_area_size()
	var x := (room.x - WIDE) / 2.0
	var y := room.y * FROM_TOP
	position = Vector2(-WIDE - 20.0, y)
	show()
	_sounds.play(&"power", 1.15)
	_sounds.buzz(35)
	_show = create_tween()
	_show.tween_property(self, "position:x", x, IN_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_show.tween_interval(STAYS)
	_show.tween_property(self, "position:x", room.x + 20.0, OUT_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_show.tween_callback(_next)


func _fill(goal: Goals.Goal) -> void:
	for old: Node in _row.get_children():
		_row.remove_child(old)
		old.queue_free()
	_row.add_child(ShopScreen.make_picture(goal.icon, Vector2.ONE * 72.0))
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation", -2)
	lines.add_child(LevelCard.make_line("Secret goal!" if goal.is_secret else goal.heading, 26, LevelCard.GOLD))
	lines.add_child(LevelCard.make_line(goal.text, 26, Color.WHITE))
	_row.add_child(lines)
	_row.add_child(GoalsScreen.make_reward(goal, false))
