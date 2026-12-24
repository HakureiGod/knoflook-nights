class_name LevelCards
extends ColorRect
## Three cards to choose from at every new level. The game stands still while they are shown.

## The chosen card's picture has landed in the hero.
signal chosen(id: StringName)

const DIM := 0.7
const DEAL_WAIT := 0.07  # each card a little after the one above
## You are still steering when the cards appear: a tap only counts after this.
const GUARD_SECONDS := 0.45
const FLY_WAIT := 0.12
const FLY_SECONDS := 0.24
const LANDED_SIZE := 0.35

var sounds: Sounds

var _open_since: int = 0
var _is_choosing: bool = false

@onready var _title: Label = %Title
@onready var _list: VBoxContainer = %Cards


func show_cards(level: int, cards: Array[Build.Card]) -> void:
	_title.text = "Level %d" % level
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	for number: int in cards.size():
		var card := LevelCard.new(cards[number])
		_list.add_child(card)
		card.tapped.connect(_choose.bind(card))
		card.deal(DEAL_WAIT * number, sounds)
	if not visible:
		color.a = 0.0
	show()
	create_tween().tween_property(self, "color:a", DIM, 0.15)
	_title.modulate.a = 1.0
	_title.pivot_offset = _title.size / 2.0
	_title.scale = Vector2.ONE * 1.6
	create_tween().tween_property(_title, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_open_since = Time.get_ticks_msec()
	_is_choosing = true


## Only draws them. Nobody can tap.
func warm_up(cards: Array[Build.Card]) -> void:
	_title.text = "Level 0123456789"
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	for card: Build.Card in cards:
		_list.add_child(LevelCard.new(card))
	_is_choosing = false
	color.a = DIM
	_title.modulate.a = 1.0
	show()


func _choose(card: LevelCard) -> void:
	if not _is_choosing or Time.get_ticks_msec() - _open_since < GUARD_SECONDS * 1000.0:
		return
	_is_choosing = false
	sounds.play(&"choose")
	for other: LevelCard in _list.get_children():
		if other != card:
			other.drop()
	_fly(card.pick(), card.id)


## The hero is always in the middle of the screen: that's where the picture goes.
func _fly(picture: TextureRect, id: StringName) -> void:
	var full_size := picture.size
	picture.pivot_offset = full_size / 2.0
	add_child(picture)
	var fly := create_tween()
	fly.tween_property(picture, "scale", Vector2.ONE * 1.5, FLY_WAIT).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fly.tween_property(picture, "position", (size - full_size) / 2.0, FLY_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fly.parallel().tween_property(picture, "scale", Vector2.ONE * LANDED_SIZE, FLY_SECONDS)
	fly.parallel().tween_property(self, "color:a", 0.0, FLY_SECONDS)
	fly.parallel().tween_property(_title, "modulate:a", 0.0, FLY_SECONDS * 0.5)
	fly.tween_callback(func() -> void:
		picture.queue_free()
		hide()
		chosen.emit(id))
