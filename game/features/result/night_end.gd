class_name NightEnd
extends ColorRect
## The end of a night: a moment of slow motion, then the result with one big button to play again.

signal again
signal left

const HELD_OUT := "You held out for"
const REACHED_DAWN := "You reached dawn!"
const FELL_AFTER_DAWN := "You reached dawn\nand held out for"
const SLOW := 0.25
const FALL_SECONDS := 0.8  # from dying to the result
const FADE_SECONDS := 0.2
const DIM := 0.9
const GUARD_SECONDS := 0.35  # you are still steering: a tap only counts after this
const ICON_SIZE := 96.0

var _show: Tween
var _open_since: int = 0

@onready var _time: Label = %Time
@onready var _numbers: Label = %Numbers
@onready var _weapons: HBoxContainer = %Weapons
@onready var _charms: HBoxContainer = %Charms


func _ready() -> void:
	%AgainButton.pressed.connect(_leave.bind(again))
	%LeaveButton.pressed.connect(_leave.bind(left))


## Another scene must never start slowed down or standing still.
func _exit_tree() -> void:
	stop()


## title: above the time. wait: the seconds of slow motion before it.
func begin(time: String, killed: int, build: Build, title: String = HELD_OUT, wait: float = FALL_SECONDS) -> void:
	%Title.text = title
	_time.text = time
	_numbers.text = "Level %d\n%d killed\n%d gold" % [build.level, killed, build.gold]
	_fill(_weapons, build.weapons().map(func(kind: WeaponKind) -> StringName: return kind.id), build)
	_fill(_charms, build.charm_ids(), build)
	Engine.time_scale = SLOW if wait > 0.0 else 1.0
	_show = create_tween().set_ignore_time_scale(true)
	_show.tween_interval(wait)
	_show.tween_callback(_open)
	_show.tween_property(self, "color:a", DIM, FADE_SECONDS)


## Back to a running game.
func stop() -> void:
	if _show != null:
		_show.kill()
	Engine.time_scale = 1.0
	if visible:
		hide()
		get_tree().paused = false


func _open() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = true
	color.a = 0.0
	_open_since = Time.get_ticks_msec()
	show()


func _leave(way: Signal) -> void:
	if not visible or Time.get_ticks_msec() - _open_since < GUARD_SECONDS * 1000.0:
		return
	stop()
	way.emit()


## What the hero carried, each with its level.
func _fill(row: HBoxContainer, ids: Array, build: Build) -> void:
	for old: Node in row.get_children():
		row.remove_child(old)
		old.queue_free()
	for id: StringName in ids:
		var one := VBoxContainer.new()
		one.add_child(LevelCard.make_icon(id, ICON_SIZE))
		var level := Label.new()
		level.text = "Max" if build.is_special(id) else str(build.level_of(id))
		level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		level.add_theme_font_size_override("font_size", 30)
		level.add_theme_color_override("font_color", LevelCard.GOLD)
		one.add_child(level)
		row.add_child(one)
