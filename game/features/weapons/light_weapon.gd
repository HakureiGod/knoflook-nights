class_name LightWeapon
extends Weapon
## A lantern that floats beside the hero, with a beam of light that turns round like that of a lighthouse. Whoever is
## in it gets hurt, and burns on for a while. The beam really lights up the world: every shader of the world knows it
## (night.gdshaderinc). With flash_part it lights up all round after every turn.
## Its picture is assets/art/weapons/<id>.png.

const NEAR := 0.75  # metres from the hero
const HIGH := 0.55
const FLASH_SECONDS := 0.4
const CALM_FLASH := 0.35  # how strong it is without flashes, in the settings

var light := Light.new()

var _old_angle: float = 0.0
var _turned: float = 0.0  # since the last flash
var _flash_age: float = INF
var _burst: WeaponKind
var _batch: SpriteBatch
var _image := Image.create_empty(Light.TURNS, 1, false, Image.FORMAT_R8)
var _texture: ImageTexture


func _init() -> void:
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_put_out())


func _exit_tree() -> void:
	_put_out()


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	light.half = deg_to_rad(kind.width) / 2.0
	light.reach = kind.reach
	light.count = kind.count
	if kind.flash_part > 0.0:
		_burst = kind.at_level(1)
		_burst.damage = roundi(kind.damage * kind.flash_part)
		_burst.knockback = 0.9
	if _batch == null:
		_batch = SpriteBatch.new(SpriteSheet.new({&"lamp": load(ART + kind.id + ".png")}), 6)
		_batch.let_glow(1.0)
		_batch.never_hide()
		add_child(_batch)


func tick(horde: Horde, hero: Vector2) -> void:
	var step := TAU / kind.turn_seconds * Horde.TICK
	_old_angle = light.angle
	light.angle += step
	_turned += step
	_flash_age += Horde.TICK
	var flashes := kind.flash_part > 0.0 and _turned >= TAU
	light.look(horde.map(), hero, flashes or _flash_age < FLASH_SECONDS)
	_keep_ends()
	horde.shine_on(light, hero, kind)
	if flashes:
		_turned = fmod(_turned, TAU)
		_flash_age = 0.0
		horde.flash_round(light, hero, _burst, kind.splash)
		struck.emit(&"flash")


func show_weapon(foot: Vector3, between: float) -> void:
	_batch.multimesh.visible_instance_count = 0
	var angle := lerpf(_old_angle, light.angle, between)
	for number: int in kind.count:
		var way := Vector2.from_angle(angle + TAU * number / kind.count) * NEAR
		_batch.add(&"lamp", foot + Vector3(way.x, HIGH + 0.08 * sin(angle * 3.0 + number), way.y))
	if not is_visible_in_tree():
		return
	RenderingServer.global_shader_parameter_set("beam", Vector4(fposmod(angle, TAU), light.half, light.reach, light.count))
	var left := maxf(0.0, 1.0 - (_flash_age + between * Horde.TICK) / FLASH_SECONDS)
	RenderingServer.global_shader_parameter_set("beam_flash",
		Vector2(kind.splash, left * (1.0 if Settings.flashes else CALM_FLASH)))


func _keep_ends() -> void:
	for number: int in Light.TURNS:
		_image.set_pixel(number, 0, Color(light.ends[number] / Light.MOST, 0.0, 0.0))
	if _texture == null:
		_texture = ImageTexture.create_from_image(_image)
		RenderingServer.global_shader_parameter_set("beam_ends", _texture)
	else:
		_texture.update(_image)


func _put_out() -> void:
	RenderingServer.global_shader_parameter_set("beam", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("beam_flash", Vector2.ZERO)
