class_name RetroScreen
extends TextureRect
## Draws the 3D world small and shows it enlarged, so every game pixel is a sharp square.
##
## From Knoflook Pond's PixelViewport, but measured in the phone's real pixels: each game pixel covers
## a whole number of them, on every screen. Put UI outside this node, so its text stays sharp.

## About how many game pixels fit across the screen (Knoflook Idle's fishing screen has about 210).
const PIXELS_ACROSS := 210.0
## On screens wider than a phone the height decides, so the game never gets too zoomed in.
const WIDEST_SHAPE := 0.6

signal resized_world(pixels: Vector2i)

@onready var _viewport: SubViewport = $SubViewport


func _ready() -> void:
	texture = _viewport.get_texture()
	RenderingServer.viewport_set_measure_render_time(_viewport.get_viewport_rid(), true)
	get_tree().root.size_changed.connect(_fit)
	_fit()


## Adds a 3D world to be drawn in game pixels.
func add_world(world: Node) -> void:
	_viewport.add_child(world)


func world_size() -> Vector2i:
	return _viewport.size


## How long the processor worked on drawing the last picture of the world, in milliseconds.
func draw_ms() -> float:
	return RenderingServer.viewport_get_measured_render_time_cpu(_viewport.get_viewport_rid())


## How many screen pixels one game pixel covers.
static func pixel_size(screen: Vector2i) -> int:
	return maxi(1, roundi(minf(screen.x, screen.y * WIDEST_SHAPE) / PIXELS_ACROSS))


func _fit() -> void:
	var window := get_tree().root
	var screen := window.size
	var pixel := pixel_size(screen)
	# An even height and width keep the camera's middle between two pixels everywhere.
	var small := Vector2i((Vector2(screen) / pixel / 2.0).ceil()) * 2
	_viewport.size = small
	position = Vector2.ZERO
	size = Vector2(small * pixel) / window.get_screen_transform().get_scale()
	resized_world.emit(small)
