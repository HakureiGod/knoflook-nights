class_name AnvilHint
extends HBoxContainer
## One line about fusing: that two weapons are ready for the Anvil, or, close to it, what is still missing.

const ICON := 48.0
const ANVIL := "res://assets/art/boss/anvil.png"

var _shown: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 10)
	hide()


func show_for(build: Build, is_there: bool, is_near: bool) -> void:
	var fusion: WeaponKind = build.fusions()[0]
	var is_ready := not build.ready_to_fuse().is_empty()
	var is_done := build.level_of(fusion.id) > 0
	var wanted := ""
	if is_there and not is_done and (is_ready or is_near):
		wanted = "ready" if is_ready else "%d %d" % [build.level_of(fusion.fuses[0]), build.level_of(fusion.fuses[1])]
	if wanted == _shown:
		return
	_shown = wanted
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	visible = wanted != ""
	if not visible:
		return
	var has_gone := false
	for number: int in 2:
		var part := fusion.fuses[number]
		if number == 1:
			_add_word("+", Color.WHITE)
		add_child(LevelCard.make_icon(part, ICON))
		if not is_ready:
			var evolution := build.evolution_of(part)
			var is_gone := evolution != null and build.level_of(evolution.id) > 0
			has_gone = has_gone or is_gone
			_add_word("evolved" if is_gone else "%d/%d" % [build.level_of(part), build.weapon(part).most_levels()],
				Color("ff8a7a") if is_gone else LevelCard.GOLD)
	if is_ready:
		_add_word("ready! Go to the", LevelCard.GOLD)
	else:
		_add_word("can't fuse" if has_gone else "to fuse", Color.WHITE)
		return
	var anvil := LevelCard.make_icon(fusion.id, ICON)
	anvil.texture = load(ANVIL)
	anvil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(anvil)


func _add_word(text: String, colour: Color) -> void:
	var word := Label.new()
	word.text = text
	word.add_theme_font_size_override("font_size", 32)
	word.add_theme_color_override("font_color", colour)
	add_child(word)
