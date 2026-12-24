class_name Carried
extends RefCounted
## Rows that show what the hero carries: weapons and charms with their levels, and the deals made.

const DEAL_ICON := 56.0


static func fill(row: HBoxContainer, ids: Array, build: Build, icon: float) -> void:
	for old: Node in row.get_children():
		row.remove_child(old)
		old.queue_free()
	for id: StringName in ids:
		var one := VBoxContainer.new()
		one.add_child(LevelCard.make_icon(id, icon))
		var level := Label.new()
		level.text = "Max" if build.is_special(id) else str(build.level_of(id))
		level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		level.add_theme_font_size_override("font_size", 30)
		level.add_theme_color_override("font_color", LevelCard.GOLD)
		one.add_child(level)
		row.add_child(one)


static func weapon_ids(build: Build) -> Array:
	return build.weapons().map(func(kind: WeaponKind) -> StringName: return kind.id)


static func make_deal_row(deal: Deal) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	row.add_child(ShopScreen.make_picture(deal.icon, Vector2.ONE * DEAL_ICON))
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	for part: Array in [[deal.gift, DealOffer.GIFT], [deal.price, DealOffer.PRICE]]:
		var word := LevelCard.make_line(part[0], 27, part[1])
		word.autowrap_mode = TextServer.AUTOWRAP_OFF
		lines.add_child(word)
	row.add_child(lines)
	return row
