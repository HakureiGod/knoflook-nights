class_name Visit
extends Control
## Your walk through the village: the others, the fire, the statue, the board, the hat shop and the ball. The screen of
## the game itself only says where you are and when you leave. All its cards are in here, over the picture.

signal wants_list(list: String)
signal wants_friends

const ANSWERS_WITHIN := 4.0  # metres: a villager who sees your bubble
const ANSWER_SECONDS := 0.9
const NEAR_THINGS: Dictionary[StringName, float] = {VillageView.FIRE: 4.6, VillageView.STATUE: 2.3, VillageView.BOARD: 2.5, VillageView.HATS: 2.5}  # metres
const ACTIONS: Dictionary[StringName, String] = {VillageView.FIRE: "Throw wood", VillageView.STATUE: "The statue", VillageView.BOARD: "The lists",
	VillageView.HATS: "Hat shop"}
const KICK_WAIT := 0.35  # seconds
const KICK_REACH := 0.75  # metres
const KICK := 8.5  # metres a second
const LOG_WAIT := 2.8  # seconds; the server takes one every 2.5

var is_on: bool = false  ## walking there now
var hero: Hero  ## has to be set before the first tick
var view := VillageView.new()
var villagers := Villagers.new()
var bar := VisitBar.new()
var others := Others.new()
var line := VillageLine.new()
var name_tags: NameTags
var player_card: PlayerCard
var board_card := BoardCard.new()
var winners_card := WinnersCard.new()
var hat_shop: WardrobeScreen
var ball: Ball  # null outside the village
var ball_view := BallView.new()
var nearby: StringName = &""  # what you can do something with

var _sounds: Sounds
var _online: Online
var _steering: Steering
var _camera: FieldCamera
var _screen: RetroScreen
var _puffs: VisitorView
var _words: WaveText
var _banner: GoalBanner
var _kick_left: float = 0.0  # seconds until you can kick it again
var _log_left: float = 0.0  # until you have another log
var _own_log: VillageView.Log
var _answer: int = 0
var _answer_left: float = 0.0  # until a villager answers your bubble


func _init(sounds: Sounds, online: Online) -> void:
	_sounds = sounds
	_online = online
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hat_shop = WardrobeScreen.new(sounds)
	player_card = PlayerCard.new(sounds, online)


func set_up(steering: Steering, camera: FieldCamera, screen: RetroScreen, puffs: VisitorView, words: WaveText, banner: GoalBanner) -> void:
	_steering = steering
	_camera = camera
	_screen = screen
	_puffs = puffs
	_words = words
	_banner = banner
	name_tags = NameTags.new(others, camera, screen)
	for one: Node in [name_tags, bar, player_card, board_card, winners_card, hat_shop, line]:
		add_child(one)
	hat_shop.closed.connect(func() -> void:
		if is_on and line.look != Wardrobe.key_of(Characters.current()):
			meet_others())  # so they see it too
	board_card.chosen.connect(func(list: String) -> void:
		_sounds.play(&"choose")
		board_card.close()
		wants_list.emit(list))
	board_card.wants_friends.connect(func() -> void:
		_sounds.play(&"choose")
		board_card.close()
		wants_friends.emit())
	bar.acted.connect(_do_something)
	bar.showed.connect(_show_emote)
	view.landed.connect(func() -> void: _sounds.play(&"fire", 0.8))
	view.grew.connect(_celebrate_fire)
	line.kicked.connect(_hear_kick)
	line.burned.connect(_hear_log)
	line.changed.connect(func() -> void: bar.show_state(line))
	line.came.connect(others.come)
	line.went.connect(func(number: int) -> void:
		player_card.forget(number)
		others.leave(number))
	line.showed.connect(others.show_emote)
	_online.crowned.connect(show_winner)
	_online.settled.connect(func(_result: Online.Result) -> void:
		if is_on and line.state == VillageLine.State.OFF and Account.sent != "":
			meet_others())


## A new place, with or without a village in it.
func use(map: WorldMap) -> void:
	view.use(map)
	villagers.use(map)
	ball = Ball.new(map, map.ball_at) if map.ball_at != Vector2.INF else null
	if ball != null:
		ball.scored.connect(_cheer)
	ball_view.show_ball(ball)
	stop()


func begin() -> void:
	is_on = true
	bar.begin()
	others.begin()
	_online.look_for_winners()
	show_winner()
	meet_others()


## Closes what is open. Returns false when nothing was.
func go_back() -> bool:
	for card: Control in [hat_shop, board_card, winners_card, player_card]:
		if card.visible:
			card.call(&"close")
			return true
	return false


func tick(delta: float) -> void:
	view.show_village(delta)
	villagers.show_villagers(hero.place, is_on, delta)
	if is_on:
		_walk(delta)


## With a name, and with internet.
func meet_others() -> void:
	if Account.name != "" and Account.name != Account.sent:
		_online.sync()  # and then again
	line.begin(_online.server, Wardrobe.key_of(Characters.current()))
	bar.show_state(line)


func stop() -> void:
	is_on = false
	line.stop()
	others.clear()
	player_card.close()
	board_card.close()
	winners_card.close()
	nearby = &""
	hat_shop.hide()
	_words.stop()
	_log_left = 0.0
	bar.show_action("")
	bar.hide()
	_answer_left = 0.0


func _walk(delta: float) -> void:
	line.walk(hero.place, delta)
	bar.show_state(line)
	var is_walking := not hero.heading.is_zero_approx()
	if is_walking and bar.are_emotes_open():
		bar.open_emotes(false)
	var own := others.own
	var dances := own != null and own.emote == Emotes.DANCE and not is_walking
	hero.lift(Emotes.hop(own.age) if dances else 0.0)
	if dances:
		hero.look(-1.0 if Emotes.looks_left(own.age) else 1.0)
	if _answer_left > 0.0:
		_answer_left -= delta
		var friend := villagers.nearest(hero.place, ANSWERS_WITHIN)
		if _answer_left <= 0.0 and friend != null:
			others.show_bubble(friend, _answer)
	others.show_others(hero.place, delta)
	if ball != null:
		_play_ball(delta)
	_log_left = maxf(0.0, _log_left - delta)
	nearby = _what_is_near()
	bar.show_action(ACTIONS.get(nearby, ""), nearby != VillageView.FIRE or _log_left <= 0.0)


func _what_is_near() -> StringName:
	var places: Dictionary[StringName, Vector2] = {VillageView.FIRE: view.fire, VillageView.STATUE: view.statue, VillageView.BOARD: view.board,
		VillageView.HATS: view.hats}
	var found := &""
	var nearest := 1.0  # as a part of how near you have to be
	for what: StringName in places:
		var part := hero.place.distance_to(places[what]) / NEAR_THINGS[what]
		if part < nearest:
			nearest = part
			found = what
	return found


func _do_something() -> void:
	if nearby != VillageView.FIRE:
		_steering.release()  # a finger may still be steering
	match nearby:
		VillageView.FIRE when _log_left <= 0.0:
			_log_left = LOG_WAIT
			_sounds.play(&"swing", 0.8)
			_sounds.buzz(15)
			hero.look(view.fire.x - hero.place.x)
			_own_log = view.throw_log(hero.place)
			line.throw_log()
		VillageView.STATUE:
			_sounds.play(&"choose")
			winners_card.begin(Winners.all)
		VillageView.BOARD:
			_sounds.play(&"choose")
			board_card.begin()
		VillageView.HATS:
			_sounds.play(&"hello")
			hat_shop.begin_shop(Characters.current())


## You walk into it. Harder when you come straight at it.
func _play_ball(delta: float) -> void:
	ball.tick(delta)
	ball_view.show_ball(ball)
	_kick_left = maxf(0.0, _kick_left - delta)
	var way := ball.place - hero.place
	if _kick_left > 0.0 or ball.height > 1.0 or way.length() > KICK_REACH or hero.heading.length() < 0.2 or way.dot(hero.heading) < 0.0:
		return
	_kick_left = KICK_WAIT
	var speed := (hero.heading.normalized() + way.normalized() * 0.6).normalized() * KICK * hero.heading.length()
	var from := ball.place
	ball.kick(from, speed, maxi(0, line.you))
	line.kick(from, speed)
	_sounds.play(&"land", 1.4)
	_sounds.buzz(10)


## The server tells every kick in the same order to everybody. Yours is on its way already, unless somebody else was
## quicker.
func _hear_kick(number: int, from: Vector2, speed: Vector2, ago: float) -> void:
	if ball == null or number == line.you and ball.kicker == number:
		return
	ball.kick(from, speed, number)
	if ago > 0.0:
		ball.scored.disconnect(_cheer)  # that was before you came
		ball.tick(minf(ago, Ball.LONELY))
		ball.scored.connect(_cheer)
	elif hero.place.distance_to(from) < 8.0:
		_sounds.play(&"land", 1.4)


func _cheer() -> void:
	if not is_on:
		return
	var who := others.all[ball.kicker].guest.name if others.all.has(ball.kicker) else ""  # yourself isn't one of them
	_sounds.play(&"prize")
	_puffs.puff(ball.home)
	_words.say("Goal!" if who == "" else "Goal!\n" + who, LevelCard.GOLD)


## number: who threw it. Yours is in the air already.
func _hear_log(number: int, heat: float) -> void:
	if number == line.you and _own_log != null and view.is_flying(_own_log):
		_own_log.heat = heat
	elif number == 0 or number == line.you or not others.all.has(number):
		view.set_heat(heat)
	else:
		view.throw_log(others.all[number].place, heat)


func _celebrate_fire() -> void:
	if not is_on:
		return
	_sounds.play(&"brighter")
	if view.stage() < VillageView.PEAK:
		return
	_sounds.play(&"jackpot")
	_sounds.buzz(60)
	var news := Goals.Goal.new()
	news.heading = "What a fire!"
	news.text = "It can't get any higher than this"
	news.icon = "village/log_0"
	_banner.tell([news] as Array[Goals.Goal])


func show_winner() -> void:
	var winner := Winners.today()
	view.show_statue()
	name_tags.statue = view.over_statue()
	name_tags.statue_name = winner.name if winner != null else ""


func _show_emote(emote: int) -> void:
	_sounds.play(&"choose")
	others.show_own(emote)
	line.show_emote(emote)
	_answer = emote
	_answer_left = ANSWER_SECONDS


func tap(at: Vector2) -> void:
	if not is_on or player_card.visible or hat_shop.visible or board_card.visible or winners_card.visible:
		return
	var pixels := Vector2(_screen.world_size())
	var other := others.find_at((at - _screen.position) / _screen.size * pixels, _camera, pixels.y)
	if other != null:
		_sounds.play(&"choose")
		player_card.begin(other.guest)
