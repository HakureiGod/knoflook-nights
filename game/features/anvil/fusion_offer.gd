class_name FusionOffer
extends Question
## At the Anvil: shows which two weapons can become which one, and asks. The game stands still.

signal accepted(fused: WeaponKind)
signal declined

const ICON := 144.0

var fusion: WeaponKind  ## the one it asks about


func begin(offered: WeaponKind) -> void:
	fusion = offered
	_clear()
	_add_line("Fuse these two?", 52, Color.WHITE)
	var parts := HBoxContainer.new()
	parts.alignment = BoxContainer.ALIGNMENT_CENTER
	parts.add_theme_constant_override("separation", 24)
	parts.add_child(LevelCard.make_icon(fusion.fuses[0], ICON))
	parts.add_child(_make_word("+"))
	parts.add_child(LevelCard.make_icon(fusion.fuses[1], ICON))
	_list.add_child(parts)
	var new := LevelCard.make_icon(fusion.id, ICON * 1.5)
	new.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_list.add_child(new)
	_add_line(fusion.name, 56, LevelCard.GOLD)
	_add_line(fusion.text, 34, Color("c8d3e0"))
	_add_line("Frees a weapon slot", 30, Color("9fd18e"))
	_add_button("Fuse!", 56, true, func() -> void: accepted.emit(fusion))
	_add_button("Not now", 36, false, declined.emit)
	_add_line("Then a chest may evolve them", 26, Color("9aa5b5"))
	_open()


func _make_word(text: String) -> Label:
	var word := Label.new()
	word.text = text
	word.add_theme_font_size_override("font_size", 72)
	return word
