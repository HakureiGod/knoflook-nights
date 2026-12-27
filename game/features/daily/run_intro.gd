class_name RunIntro
extends ColorRect
## The dark between the campfire and a daily run or a boss rush. It says where you go and what is special, while the world of today is
## made behind it.

signal covered  ## all dark: make the world now

const DARKENS := 0.3  # seconds
const STAYS := 1.3
const OPENS := 0.45
const DARK := Color("0d0b14")

var _words := VBoxContainer.new()
var _show: Tween


func _init() -> void:
	color = DARK
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	_words.custom_minimum_size.x = 640.0
	_words.add_theme_constant_override("separation", 18)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(_words)
	hide()


func begin(plan: DailyRun.Plan) -> void:
	tell(Places.find(plan.place).name, plan.rule.icon, plan.rule.name, plan.rule.text)


func tell(where: String, icon: String, title: String, text: String) -> void:
	for old: Node in _words.get_children():
		_words.remove_child(old)
		old.queue_free()
	_add(where, 44, Color.WHITE)
	var picture := ShopScreen.make_picture(icon, Vector2.ONE * 150.0)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_words.add_child(picture)
	_add(title, 76, LevelCard.GOLD)
	_add(text, 36, Color("cfc8e0"))
	stop()
	modulate.a = 0.0
	show()
	_show = create_tween()
	_show.tween_property(self, "modulate:a", 1.0, DARKENS)
	_show.tween_interval(0.05)  # so it is really drawn before the work begins
	_show.tween_callback(covered.emit)
	_show.tween_interval(STAYS)
	_show.tween_property(self, "modulate:a", 0.0, OPENS)
	_show.tween_callback(hide)


func stop() -> void:
	if _show != null:
		_show.kill()
	hide()


func _add(text: String, font_size: int, colour: Color) -> void:
	var line := LevelCard.make_line(text, font_size, colour)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.add_child(line)
