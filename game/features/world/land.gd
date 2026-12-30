class_name Land
extends Node3D
## The part of the world round the hero, in blocks. New ones are made just before they come into sight, and
## those left behind are removed.

const AHEAD := 7.0  # metres beyond what you can see, so a block is ready in time
const BESIDE := 5.0
const TALLEST_TREE := 5.0  # a tree below the screen still sticks up into it
const KEPT := 10.0  # metres beyond that before a block goes, so walking to and fro doesn't rebuild it

## Metres further up than you can see from the hero, for when the camera is up there.
var extra_above: float = 0.0

var _map: WorldMap
var _camera: FieldCamera
var _sheet := SpriteSheet.new(Scenery.pictures())
var _blocks: Dictionary[Vector2i, GroundBlock] = {}
var _making: GroundBlock = null  # not finished yet
var _step: int = 0
var _glow := GlowMap.new()
var _wade := WadeMap.new()


func _init(map: WorldMap, camera: FieldCamera) -> void:
	_map = map
	_camera = camera


## Another world, made at once.
func start_over(hero: Vector2) -> void:
	forget()
	while not finish(hero, 1000000):
		pass


## Everything of the old world is gone. The new one comes with finish().
func forget() -> void:
	for block: Vector2i in _blocks:
		_blocks[block].queue_free()
	_blocks.clear()
	_making = null
	if not _map.has_lamps():
		GlowMap.put_out()
	if not _map.has_shallows():
		WadeMap.put_away()


## Works on it for about this long. Returns whether all you can see is there.
func finish(hero: Vector2, microseconds: int) -> bool:
	var until := Time.get_ticks_usec() + microseconds
	while Time.get_ticks_usec() < until:
		if not follow(hero):
			if _map.has_lamps():
				_light_up(hero)
			return true
	return false


## Call it every frame. Makes at most one part of a block. Returns whether it had something to make.
func follow(hero: Vector2) -> bool:
	if _making != null:
		if _making.build(_step, _sheet):
			_step += 1
		else:
			var has_light := not _making.lights.is_empty() or _making.shallows != null
			_making = null
			if has_light and is_inside_tree():
				_light_up(hero)
		return true
	var next := _nearest_missing(hero)
	if next.has_area():
		_making = GroundBlock.new(_map, next.position)
		_step = 0
		_blocks[next.position] = _making
		add_child(_making)
		return true
	_remove_far(hero)
	return false


func _light_up(hero: Vector2) -> void:
	var lights := VillageView.lights_of(_map)
	for block: GroundBlock in _blocks.values():
		lights.append_array(block.lights)
	_glow.draw(lights, hero)
	if not _map.has_shallows():
		return
	var shallows: Dictionary[Vector2i, Image] = {}
	for at: Vector2i in _blocks:
		if _blocks[at].shallows != null:
			shallows[at * WorldMap.BLOCK] = _blocks[at].shallows
	_wade.draw(shallows, hero)


## Something was taken away here.
func renew(area: Rect2i) -> void:
	for block: Vector2i in _blocks:
		if area.intersects(Rect2i(block * WorldMap.BLOCK, Vector2i.ONE * WorldMap.BLOCK)):
			_blocks[block].renew_things(_sheet)


func block_count() -> int:
	return _blocks.size()


## The squares you could see soon.
func _wanted(hero: Vector2) -> Rect2:
	var above := _camera.sight_above() + extra_above
	var side := _camera.half_width() * (1.0 + above * _camera.widening()) + BESIDE
	return Rect2(hero.x - side, hero.y - above - AHEAD, side * 2.0,
		above + AHEAD + _camera.sight_below() + TALLEST_TREE + BESIDE)


## The missing block nearest to the hero as a square of 1 by 1, or an empty one when all are there.
func _nearest_missing(hero: Vector2) -> Rect2i:
	var wanted := _wanted(hero)
	var first := WorldMap.block_of(wanted.position)
	var last := WorldMap.block_of(wanted.end)
	var found := Rect2i()
	var least := INF
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			if _blocks.has(Vector2i(x, y)):
				continue
			var away := ((Vector2(x, y) + Vector2(0.5, 0.5)) * WorldMap.BLOCK).distance_squared_to(hero)
			if away < least:
				least = away
				found = Rect2i(x, y, 1, 1)
	return found


func _remove_far(hero: Vector2) -> void:
	var kept := _wanted(hero).grow(KEPT)
	for block: Vector2i in _blocks.keys():
		if not kept.intersects(Rect2(block * WorldMap.BLOCK, Vector2.ONE * WorldMap.BLOCK)):
			_blocks[block].queue_free()
			_blocks.erase(block)
			_map.forget_far(hero)
