class_name BookPage
extends Control
## One page of the recipe book, in big square pixels: the cover, or one recipe. A recipe you haven't made yet shows a
## dark shape and a riddle.

const PIXEL := 6.0
const PICTURE := 288.0
const PART := 96.0
const PAPER := Color("f0e0b8")
const PAPER_DARK := Color("dcc794")
const PAPER_EDGE := Color("b89a66")
const INK := Color("452c1c")
const FADED := Color("8a6844")
const RED := Color("a8381c")
const SHADOW := Color("6b4c34")
const LEATHER := Color("8a3422")
const LEATHER_DARK := Color("5c2018")
const GOLD := Color("f2c230")
const GOLD_DARK := Color("b07c1c")
const BOBS_PER_SECOND := 0.5

var recipe: WeaponKind  # null for the cover

var _lines := VBoxContainer.new()
var _picture: TextureRect


func _init(shown: WeaponKind = null) -> void:
	recipe = shown
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lines.offset_left = 54.0
	_lines.offset_right = -48.0
	_lines.offset_top = 40.0
	_lines.offset_bottom = -36.0
	_lines.alignment = BoxContainer.ALIGNMENT_CENTER
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.add_theme_constant_override("separation", 14)
	add_child(_lines)
	if recipe == null:
		_fill_cover()
	else:
		_fill_recipe()


## The picture floats up and down, in whole pixels.
func move(seconds: float) -> void:
	if _picture != null:
		_picture.position.y = PIXEL * roundf(1.6 * sin(seconds * TAU * BOBS_PER_SECOND))


func _fill_cover() -> void:
	var is_full := Recipes.is_full()
	var words := LEATHER_DARK if is_full else GOLD
	_add("Recipes", 84, words)
	_add_picture("icons/garlic_power", PICTURE, true)
	_add("%d of %d found" % [Recipes.found_count(), Recipes.all.size()] if not is_full else "Every recipe found!", 38, words)


func _fill_recipe() -> void:
	var is_found := Recipes.has(recipe.id)
	var is_fusion := not recipe.fuses.is_empty()
	_add("Fusion" if is_fusion else "Evolution", 30, FADED)
	_add(recipe.name if is_found else "???", 56, RED if is_found else INK)
	_add_picture("icons/" + recipe.id, PICTURE, is_found)
	_add(recipe.text if is_found else recipe.riddle, 34, INK)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 26)
	var weapon := WeaponKind.find(WeaponKind.load_all(), recipe.fuses[0] if is_fusion else recipe.evolves_from)
	var is_known := is_found or weapon.is_unlocked()
	row.add_child(_make_part(weapon.id, is_known))
	var plus := LevelCard.make_line("+", 60, INK)
	plus.add_theme_constant_override("outline_size", 0)
	plus.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(plus)
	row.add_child(_make_part(recipe.fuses[1] if is_fusion else recipe.needs, is_found))
	_lines.add_child(row)
	if is_known:
		_add(_how(weapon.name, is_found), 28, FADED)
		return
	if weapon.found_in != &"":
		_add("Its weapon lies hidden in %s" % Places.name_inside(weapon.found_in), 30, FADED)
	for goal: Goals.Goal in Goals.all:
		if goal.id == weapon.unlocked_by:
			_add("or comes when you do this:", 28, FADED)
			_add(goal.text, 32, RED)


func _how(weapon: String, is_found: bool) -> String:
	if not recipe.fuses.is_empty():
		return "Bring both weapons to level %d and take them to the Anvil" % WeaponKind.EVOLVES_AT
	var item := "the missing item"
	if is_found:
		item = "the " + Build.name_of_charm(recipe.needs)
	return "Bring the %s to level %d, carry %s and open a chest" % [weapon, WeaponKind.EVOLVES_AT, item]


func _add(text: String, font_size: int, colour: Color) -> void:
	var line := LevelCard.make_line(text, font_size, colour)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("outline_size", 0)  # it's ink
	_lines.add_child(line)


func _add_picture(path: String, room: float, is_known: bool) -> void:
	var place := Control.new()
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place.custom_minimum_size = Vector2.ONE * room
	place.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_picture = ShopScreen.make_picture(path, Vector2.ONE * room)
	place.add_child(_picture)
	_lines.add_child(place)
	if not is_known:
		_darken(_picture)


## One of the two things you need. An unknown one is only a question mark: its shape would give it away.
func _make_part(id: StringName, is_known: bool) -> Control:
	var place := Panel.new()
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place.custom_minimum_size = Vector2.ONE * (PART + 36.0)
	place.add_theme_stylebox_override("panel", LevelCard.make_box(PAPER_DARK, PAPER_EDGE))
	if is_known:
		var icon := LevelCard.make_icon(id, PART)
		icon.position = Vector2.ONE * 18.0
		place.add_child(icon)
	else:
		place.add_child(_make_mark(72, FADED))
	return place


func _darken(picture: TextureRect) -> void:
	var shape := ShaderMaterial.new()
	shape.shader = Figure.SHAPE
	shape.set_shader_parameter(&"dark", SHADOW)
	picture.material = shape
	var mark := _make_mark(140, PAPER)
	mark.add_theme_color_override("font_outline_color", INK)
	mark.add_theme_constant_override("outline_size", 24)
	picture.add_child(mark)


func _make_mark(font_size: int, colour: Color) -> Label:
	var mark := LevelCard.make_line("?", font_size, colour)
	mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.add_theme_constant_override("outline_size", 0)
	return mark


func _draw() -> void:
	if recipe == null:
		draw_cover(self, Rect2(Vector2.ZERO, size).grow(PIXEL * 3.0), true)
	else:
		_draw_paper()


## Also what lies under the pages.
static func draw_cover(on: Control, area: Rect2, has_corners: bool) -> void:
	var is_full := Recipes.is_full()
	var leather := GOLD if is_full else LEATHER
	var dark := GOLD_DARK if is_full else LEATHER_DARK
	var metal := LEATHER if is_full else GOLD
	on.draw_rect(area, dark)
	on.draw_rect(area.grow(-PIXEL), leather)
	if not has_corners:
		return
	on.draw_rect(Rect2(area.position + Vector2(PIXEL * 6.0, PIXEL), Vector2(PIXEL, area.size.y - PIXEL * 2.0)), dark)  # the fold
	on.draw_rect(area.grow_individual(-PIXEL * 9.0, -PIXEL * 5.0, -PIXEL * 5.0, -PIXEL * 5.0), metal, false, PIXEL)
	for corner: Vector2 in [Vector2.RIGHT, Vector2.ONE]:
		for step: int in 7:  # a triangle of metal
			var wide := PIXEL * (7 - step)
			var at := area.position + corner * area.size
			at.y += PIXEL * step if corner.y == 0.0 else -PIXEL * (step + 1)
			on.draw_rect(Rect2(at - Vector2(wide, 0.0), Vector2(wide, PIXEL)), metal)


func _draw_paper() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER_EDGE)
	draw_rect(Rect2(Vector2.ZERO, size - Vector2.ONE * PIXEL), PAPER)
	for step: int in 3:  # darker toward the fold
		draw_rect(Rect2(PIXEL * step * 2.0, 0.0, PIXEL * 2.0, size.y - PIXEL), PAPER_DARK.lerp(PAPER, step / 3.0))
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(recipe.id)
	for spot: int in 34:  # it's an old book
		var at := Vector2(luck.randi_range(8, int(size.x / PIXEL) - 6), luck.randi_range(2, int(size.y / PIXEL) - 4)) * PIXEL
		draw_rect(Rect2(at, Vector2(luck.randi_range(1, 3), 1) * PIXEL), PAPER_DARK.lerp(PAPER, 0.45))
	for bite: int in 9:  # and its edge is worn
		var y := luck.randi_range(2, int(size.y / PIXEL) - 6) * PIXEL
		draw_rect(Rect2(size.x - PIXEL * 2.0, y, PIXEL, PIXEL * luck.randi_range(1, 3)), PAPER_EDGE)
