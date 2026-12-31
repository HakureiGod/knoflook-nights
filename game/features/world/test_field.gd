class_name TestField
extends Control
## The test field: a patch of Greenwood to walk round in, with a horde of slimes to fight and to see
## how many the phone can handle.

const KEEP_PURSE_EVERY := 60.0  # seconds; also whenever you leave the app
const FIRE_REACH := 5.5  # metres; its light
const ANSWERS_WITHIN := 4.0  # metres: a villager who sees your bubble
const ANSWER_SECONDS := 0.9
const NEAR_THINGS: Dictionary[StringName, float] = {VillageView.FIRE: 4.6, VillageView.STATUE: 2.3, VillageView.BOARD: 2.5, VillageView.HATS: 2.5}  # metres
const KICK_WAIT := 0.35  # seconds
const KICK_REACH := 0.75  # metres
const KICK := 8.5  # metres a second
const LOG_WAIT := 2.8  # seconds; the server takes one every 2.5
const DEAL_ICON := 44.0
const PLACE := "res://data/places/%s.json"
const WAVES := "res://data/waves/%s.json"
const BUILD_WORK := 9000  # microseconds per frame for the next place, while clouds hide it
const CAMP_FURTHER := 14.0  # metres of world more than usual, for when the camera flies off
const FREEZE_SECONDS := 0.07  # the field stands still when the hero is hit
const SKY_SEES := 34.0  # metres; further on there is mist
const CAMP_WORK := 3000  # microseconds per frame for what lies further on
const NIGHT_WORK := 1200
const HOP_SECONDS := 0.4  # off the stump
const HOP_HEIGHT := 1.1  # metres
const SET_OUT_SECONDS := 1.5  # the garlic walks by itself; steering takes over at once
const SET_OUT := Vector2(-0.35, 0.94)  # which way
const TRAP := 7  # enemies, and this many more every minute
const TRAP_MORE := 2
const BAIT := 4  # coins
const CROAKS_WITHIN := 9.0  # metres
const CROAK_AGAIN := 0.5  # seconds; many frogs are one sound
const WADES := 0.65  # times the speed of the hero, in shallow water
const CAMP_DARK := 85.0  # as dark as this many seconds into a night, so the fire glows
const CAMERA_AT_CAMP := Vector3(0.85, 0.0, 0.3)  # from the hero: the fire is in the picture too
const CAMERA_AT_BIG_FIRE := Vector3(1.6, 0.0, -0.6)
const VISIT_PETALS := 1  # for the first visit of a day
const SKY_CATCHES_UP := 1.6  # per second: how fast the light follows the hour
const FAST := 2.0  # times as fast, with the button next to pause
const FAST_ICON := preload("res://assets/art/ui/fast.png")
const BY_FIRE := 3.5  # metres
const SECOND_LIFE := 0.5  # of the most health
const SECOND_REACH := 9.0  # metres
const SECOND_PUSH := 4.0
const SECOND_SAFE := 3.0  # seconds
const SECOND_WEAPON_AT := 0.8  # seconds into the night
const LUCK_SEED := 4242
const MOST_TICKS := 3  # in one frame; after a hiccup the horde skips the rest instead of racing
const STATS_SECONDS := 0.5
const RUSH_AFTER_BOSS := 1.4  # seconds, before the level-ups
const RUSH_BEFORE_BOSS := 1.2
const RUN_WON_SECONDS := 1.4  # slowly, before the result of a daily run
const HIT_PUSH_REACH := 2.5  # metres; a hit pushes the slimes away, so you can escape
const BOSS_CHEST := 3  # upgrades
const BEFORE_LAST_FIGHT := 0.5  # the part of the lost health that comes back
const LAST_CHEST := 5
const FALLS_APART := 1.3  # seconds, before the sun comes up over a beaten Nightmare
const RED_SUN := Color("ff5a3a")
const GOLDEN_SUN := Color("ffd98a")
const ANVIL_REACH := 1.5  # metres
const ANVIL_NEAR := 4.0
const HIT_PUSH := 0.9
const LAST_FEW := 3  # of a wave in the dungeon: arrows show where they are
const TREASURE_SEEN := 6.0  # metres; from here a hint tells what to do
const MAP_EVERY := 4  # frames; the small map needs no more
const CROSS_SECONDS := 0.2  # through a door: this long to dark, and as long to light again
const CATCH_UP_AT := 3.0  # seconds into the night: goals from before they were in the game
const HARD_GOLD := 1.5  # times the gold of a normal night
const OUTSIDE_SAFE := 1.5  # seconds, coming out of the dungeon

## The game opens with the menu; tests begin with a night right away.
@export var opens_menu: bool = false

@onready var _screen: RetroScreen = %RetroScreen
@onready var _steering: Steering = %Steering
@onready var _version: Label = %Version
@onready var _stats_label: Label = %Stats
@onready var _clock: Label = %Clock
@onready var _gold: Label = %Gold
@onready var _night_end: NightEnd = %NightEnd
@onready var _report_panel: Control = %ReportPanel
@onready var _report: Label = %Report
@onready var _copy_button: Button = %CopyButton
@onready var _close_button: Button = %CloseButton

var _place := Places.FIRST  # where the night is
var _map: WorldMap
var _land: Land
var _camera := FieldCamera.new()
var _hero: Hero
var _light: Color
var _is_day: bool = false  # by the button
var _horde: Horde
var _horde_kinds: Array[EnemyKind]  # grow on a day of giants
var _horde_view: HordeView
var _waves: Waves  # null while there is a test crowd
var _sounds := Sounds.new()
var _level_up: LevelUp
var _cloves := Cloves.new()
var _clove_view := CloveView.new(_cloves)
var _coins := Cloves.new()  # they move just like cloves
var _coin_view := CoinView.new(_coins)
var _arsenal := Arsenal.new()
var _charm_work := CharmWork.new()
var _test_tools := TestTools.new(self)
var _test_screen := TestScreen.new(_test_tools, _sounds)
var _health := Health.new()
var _lives_left: int = 0  # how often the hero can still get up tonight
var _picks_weapon: bool = false  # a second one, as soon as the night has begun
var _level_heal: int = Health.LEVEL_HEAL
var _level_healed: int = 1  # health was given for the levels up to this one
var _health_bar := HealthBar.new(_camera)
var _flock_warning := FlockWarning.new(_camera)
var _chests := Chests.new()
var _breakables: Breakables
var _finds := Finds.new()
var _layout: Layout  # where everything of this night lies
var _explored: Explored  # what the hero has seen of this world
var _small_map := SmallMap.new()
var _map_screen := MapScreen.new()
var _hidden: Hidden  # null in the camp
var _find_view := FindView.new()
var _treasure: TreasureMap  # null in the camp
var _treasure_view := TreasureView.new(_camera)
var _eat_show := EatShow.new()
var _sparkles := HealingSparkles.new()
var _eaten: int = 0  # the health that the last food gave
var _numbers := DamageNumbers.new(_camera)
var _bomb: Bomb  # null while there is none
var _bomb_ring := BombRing.new()
var _chest_view := ChestView.new()
var _visitors := Visitors.new()
var _visitor_view := VisitorView.new()
var _shop_screen := ShopScreen.new(_sounds)
var _spots := Spots.new()
var _spot_view := SpotView.new(_camera)
var _dungeon: Dungeon
var _dungeon_view := DungeonView.new()
var _candle: int = 0  # the number of its kind
var _candle_health: int = 1
var _room_view := RoomView.new()
var _is_inside: bool = false  # in the dungeon
var _crossing: float = 0.0  # seconds until it is dark; the field waits
var _curtain := ColorRect.new()
var _wave_text := WaveText.new()
var _power_line := PowerLine.new()
var _shake := Shake.new()
var _hurt_edge := HurtEdge.new()
var _freeze_left: float = 0.0
var _menu := Menu.new()
var _bar := CampBar.new()
var _sky: NightSky = null
var _camp := Camp.new()
var _plant_view := PlantView.new()
var _plant_screen := PlantScreen.new(_sounds)
var _board_view := BoardView.new()
var _crowd_view := CrowdView.new()
var _village_view := VillageView.new()
var _villagers := Villagers.new()
var _visit_bar := VisitBar.new()
var _others := Others.new()
var _village_line := VillageLine.new()
var _name_tags: NameTags
var _player_card: PlayerCard
var _board_card := BoardCard.new()
var _winners_card := WinnersCard.new()
var _hat_shop := WardrobeScreen.new(_sounds)
var _ball: Ball  # null outside the village
var _ball_view := BallView.new()
var _kick_left: float = 0.0  # seconds until you can kick it again
var _nearby: StringName = &""  # what you can do something with
var _log_left: float = 0.0  # until you have another log
var _own_log: VillageView.Log
var _answer_left: float = 0.0  # until a villager answers your bubble
var _answer: int = 0
var _is_visiting: bool = false  # walking through the village
var _characters_screen := CharactersScreen.new(_sounds)
var _goals_screen := GoalsScreen.new(_sounds)
var _mail_screen := MailScreen.new(_sounds)
var _daily_screen := DailyScreen.new(_sounds)
var _book_view := BookView.new()
var _book_screen := BookScreen.new(_sounds)
var _new_recipe: WeaponKind  # to tell once its show is over
var _goal_banner := GoalBanner.new(_sounds)
var _fast_button := Button.new()
var _is_fast: bool = false  # stays on for the next nights, until the game is closed
var _has_caught_up: bool = false
var _by_fire: float = 0.0  # seconds that the hero has stayed there
var _is_in_camp: bool = false  # sitting at the fire, in the menu
var _journey: Journey  # null while you are nowhere in between
var _is_making_place: bool = false  # behind the clouds
var _clouds := Clouds.new()
var _gate := MineGate.new()
var _hop_left: float = 0.0  # seconds, off the stump
var _set_out_left: float = 0.0  # seconds that the garlic still walks by itself
var _camera_shift := Vector3.ZERO  # from the hero
var _pause_screen := PauseScreen.new(_sounds)
var _settings_screen := SettingsScreen.new(_sounds)
var _online := Online.new()
var _name_screen := NameScreen.new(_sounds, _online)
var _google_screen := GoogleScreen.new(_sounds, _online)
var _is_first_sign_in: bool = false
var _place_path: String = ""  # the list this night belongs to, until you know your place in it
var _list_screen := ListScreen.new(_sounds, _online)
var _friends_screen := FriendsScreen.new(_sounds, _online)
var _deal_offer := DealOffer.new()
var _deals_made := HBoxContainer.new()  # their pictures, under the gold
var _things_bought: int = 0
var _pointers := Pointers.new(_camera)
var _boss: Boss  # null while there is none
var _anger: float = 0.0  # how red the Nightmare is; follows its health smoothly
var _boss_due: int = -1  # its kind; its show begins as soon as nothing else is going on
var _wages := Wages.new()
var _since_croak: float = 1.0
var _since_dug: float = 1.0  # seconds since the sound of moving soil
var _sunrise: Sunrise  # null while no light sweeps over the field
var _sun_view := SunView.new(_camera)
var _is_dawn: bool = false  # the red light has burnt everyone, for the last fight
var _has_won: bool = false
var _dawn_waits: bool = false  # its show begins as soon as nothing else is going on
var _dawn_show := DawnShow.new(_sounds)
var _dawn_choice := DawnChoice.new()
var _boss_show := BossShow.new(_sounds)
var _boss_fall: BossFall
var _lantern_view: LanternView
var _boss_bar := BossBar.new()
var _carried_bar := CarriedBar.new()
var _soil_view := SoilView.new()
var _mine_view := MineView.new()
var _marsh_view := MarshView.new()
var _wisps: Wisps  # null outside the marsh
var _wisp_view := WispView.new()
var _carts: Carts = null  # only in a mine
var _cart_damage: int = 0
var _kinds: Array[EnemyKind] = EnemyKind.load_all()
var _root_view := RootView.new(_camera)
var _soul_view := SoulView.new()
var _bat_view := GiantBatView.new(_camera)
var _toad_view := GiantToadView.new(_camera)
var _grove: Grove
var _mist := Mist.new()
var _grove_damage: int = 0
var _hunt := SoulHunt.new()  # the souls of the Grave Candle
var _hunt_view := HuntView.new()
var _anvil := AnvilView.new(_sounds)
var _chest_show := ChestShow.new(_sounds)
var _evolution_show := EvolutionShow.new(_sounds)
var _treasure_show := TreasureShow.new(_sounds)
var _evolve_hint := EvolveHint.new()
var _anvil_hint := AnvilHint.new()
var _fusion_offer := FusionOffer.new()
var _fusion_show := FusionShow.new(_sounds)
var _may_evolve_all: bool = false  # after a "Not now" at the Anvil, chests may use up its weapons
var _kept: Array[StringName] = []  # weapons that chests leave alone for the Anvil
var _declined: Array[StringName] = []  # fusions; the Anvil asks again after the hero has walked away
var _bursts: Bursts
var _hero_looks: Dictionary[StringName, int] = {}  # the numbers of their pictures in _bursts
var _killed: int = 0
var _tally := Tally.new()
var _purse_kept_at: float = 0.0  # seconds of the night
var _run_result: DailyRun.Result = null  # of the daily run, once it is over
var _is_test_night: bool = false:  # a test button helped, so it can't be the best night
	set(is_one):
		_is_test_night = is_one
		if is_one:
			Goals.is_trial = true
var _run_intro := RunIntro.new()
var _is_rush_next: bool = false  # what the intro leads to
var _rush_wait: float = 0.0  # seconds until something comes
var _has_levels: bool = false  # those before the next boss
var _rush_result: BossRush.Result = null
var _home: StringName = &""  # the place you came from, while you play the daily run
var _boss_since: float = -1.0  # seconds of the night
var _run_is_won: bool = false  # its boss fell this tick
var _hints := Hints.new()
var _hint_view := HintView.new()
var _tick_time: float = 0.0
var _last_frame_usec: int = 0
var _stats := FrameStats.new()
var _measure := HordeMeasure.new()


func _ready() -> void:
	_map = GroundMap.from_file(PLACE % _place) as WorldMap
	_map.begin(randi())
	for problem: String in _map.errors:
		push_error("%s: %s" % [_place, problem])
	add_child(_sounds)
	_level_up = LevelUp.new(%LevelCards, %LevelBar, %Level, _sounds)
	add_child(_level_up)
	_level_up.build_changed.connect(_use_build)
	_level_up.stopped.connect(_steering.release)  # the finger may be lifted while the game stands still
	_level_up.went_on.connect(func() -> void:
		_last_frame_usec = 0  # choosing isn't a slow frame
		_health.heal(_level_heal * (_level_up.build.level - _level_healed))
		_level_healed = _level_up.build.level
		_health.keep_safe(Health.LEVEL_SAFE_SECONDS))
	add_child(_chest_show)
	add_child(_evolution_show)
	add_child(_treasure_show)
	_treasure_show.finished.connect(func() -> void: _level_up.go_on())
	add_child(_boss_show)
	_boss_show.finished.connect(_send_boss)
	add_child(_dawn_show)
	add_child(_dawn_choice)
	_dawn_show.finished.connect(func() -> void: _dawn_choice.begin(_level_up.build.gold))
	_dawn_choice.went_home.connect(func() -> void:
		_end_night(NightEnd.REACHED_DAWN, 0.0))
	_dawn_choice.stayed.connect(func() -> void:
		_waves.is_quiet = false
		_level_up.go_on())
	_evolution_show.finished.connect(_chest_show.go_on)
	%Stats.add_sibling(_evolve_hint)
	%Stats.add_sibling(_power_line)
	_evolve_hint.add_sibling(_anvil_hint)
	_anvil_hint.add_sibling(_boss_bar)
	%Bottom.add_child(_carried_bar)
	add_child(_fusion_offer)
	add_child(_shop_screen)
	add_child(_deal_offer)
	_deal_offer.accepted.connect(_make_deal)
	_deal_offer.declined.connect(_level_up.go_on)
	_deals_made.alignment = BoxContainer.ALIGNMENT_END
	_gold.get_parent().add_sibling(_deals_made)
	_shop_screen.bought.connect(_hand_over)
	_shop_screen.left.connect(_leave_shop)
	add_child(_fusion_show)
	_fusion_offer.declined.connect(func() -> void:
		_declined.append(_fusion_offer.fusion.id)
		_may_evolve_all = true
		_level_up.go_on())
	_fusion_offer.accepted.connect(func(fusion: WeaponKind) -> void:
		_level_up.build.fuse(fusion.id)
		_count_goal(&"fused")
		_find_recipe(fusion)
		_fusion_show.begin(fusion))
	_fusion_show.finished.connect(func() -> void:
		_tell_recipe()
		_use_build()
		_sounds.play(&"power")
		_level_up.go_on())
	_chest_show.finished.connect(func() -> void:
		_tell_recipe()
		_use_build()
		_sounds.play(&"power")
		_level_up.go_on())
	_curtain.color = Color(RoomView.NOTHING, 0.0)
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_curtain)
	move_child(_curtain, _screen.get_index() + 1)
	add_child(_wave_text)
	move_child(_wave_text, _screen.get_index() + 1)
	add_child(_goal_banner)
	move_child(_goal_banner, _screen.get_index() + 1)
	add_child(_hint_view)
	move_child(_hint_view, _screen.get_index() + 1)
	add_child(_hurt_edge)
	move_child(_hurt_edge, _screen.get_index() + 1)  # under everything you read or tap
	_set_up_fast_button()
	_set_up_map()
	_set_up_pause()
	_set_up_menu()
	_night_end.sounds = _sounds
	_night_end.again.connect(_begin_night)
	_night_end.left.connect(_leave)
	_build_world()
	_screen.resized_world.connect(_fit)
	_fit(_screen.world_size())
	_light = NightLight.sky(0.0)
	NightLight.apply(_light)
	_follow_hero()
	_set_up_tests()
	_show_tests()
	if opens_menu:
		_travel(Memory.place if Places.is_open(Memory.place) else Places.FIRST)
		if _map.is_underground():  # no sky to come down from
			_go_to_camp()
		else:
			_land.extra_above = NightSky.FURTHER
			_go_to_camp(true)
			_begin_sky()
	else:
		_begin_night()


func _process(delta: float) -> void:
	_count_frame()
	if not _is_inside:
		_light = _light.lerp(_wanted_light(), 1.0 - exp(-delta * SKY_CATCHES_UP))
	NightLight.apply(_light)
	if _journey != null and _journey.is_hidden() and _map.has_shallows():
		_mist.arrive()
	_mist.blow(delta, _map.has_shallows() and not _is_inside, _is_in_camp, DailyRun.has_rule(DailyRun.FOG) and not _is_inside, _boss != null)
	if _sky == null and _journey == null:  # the camera moves then: every slow frame would show
		_layout.work(CAMP_WORK if _is_in_camp and _hop_left <= 0.0 else NIGHT_WORK)
	_camera.shift(_shake.tick(delta) * Settings.shake_part())
	_hurt_edge.show_edge(_health.part(), _screen.world_size(), delta)
	if _freeze_left > 0.0:
		_freeze_left -= delta
		return
	if _crossing > 0.0:
		_crossing -= delta
		_curtain.color.a = 1.0 - maxf(0.0, _crossing) / CROSS_SECONDS
		if _crossing <= 0.0:
			_cross_over()
		return
	_curtain.color.a = maxf(0.0, _curtain.color.a - delta / CROSS_SECONDS)
	delta *= _pace()
	if _is_in_camp:
		_sit(delta)
	elif _health.left > 0:
		_hero.walk(_way_to_walk(delta), delta)
		if _boss is GiantToad:
			_hero.place = (_boss as GiantToad).pull(_hero.place, delta)
	_camera_shift = _camera_shift.lerp(_camera_at_camp() if _is_in_camp else Vector3.ZERO, 1.0 - exp(-delta * 3.0))
	if _sky != null:
		_camera.look_up(_sky.looks_up())
	elif _journey != null:
		_camera.look_up(_journey.looks_up())
		if _is_making_place:
			_make_place()
	elif _is_in_camp:
		_camera.look_up(0.0)
	_clouds.position = _screen.position  # over the world's picture, pixel for pixel
	_clouds.size = _screen.size
	_follow_hero()
	_move_horde(delta)
	_show_map()
	_show_hints(delta)


func _show_hints(delta: float) -> void:
	var is_out := not _is_in_camp and _waves != null and _health.left > 0 and not _night_end.is_on()
	if is_out and not _hints.is_over():
		var walked := _hero.heading.length() * _hero.speed * delta if _set_out_left <= 0.0 else 0.0
		var learned := _hints.tick(delta, walked, _cloves.count > 0, _chests.lying.any(func(chest: Chests.Chest) -> bool: return chest.is_found),
			_treasure != null and _treasure.place().distance_to(_hero.place) < TREASURE_SEEN)
		if learned != &"":
			Memory.remember_hint(learned)
	_hint_view.show_hint(_hints.showing if is_out else &"", delta)


func _wanted_light() -> Color:
	if _is_day:
		return Color(Color.WHITE, 0.0)
	if _has_won:
		return Color(NightLight.MORNING, NightLight.MORNING_LANTERN)
	if _is_dawn:  # it can be called early
		return NightLight.sky(NightLight.RED_AT)
	if _map.is_underground():
		return NightLight.mine(_waves.seconds if _waves != null else 0.0)
	var seconds := CAMP_DARK if _is_in_camp or _is_visiting else _waves.seconds if _waves != null else NightLight.DARK_FROM
	return NightLight.marsh(seconds) if _map.has_shallows() else NightLight.sky(seconds)


## Twice as fast only while you walk around: a level-up, a chest or the dawn is as slow as it should be.
func _pace() -> float:
	if _waves == null or _is_in_camp or not _is_free():
		return 1.0
	return (FAST if _is_fast else 1.0) * (DailyRun.now.rule.pace if DailyRun.now != null else 1.0)


func _set_up_fast_button() -> void:
	_fast_button.custom_minimum_size = %PauseButton.custom_minimum_size
	_fast_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_fast_button.focus_mode = Control.FOCUS_NONE
	_fast_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fast_button.icon = FAST_ICON
	_fast_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fast_button.expand_icon = true
	_fast_button.pressed.connect(_switch_fast)
	%PauseButton.add_sibling(_fast_button)


func _switch_fast() -> void:
	_is_fast = not _is_fast
	_sounds.play(&"item", 1.4 if _is_fast else 0.9)
	_light_up_fast()


## Gold while it's on.
func _light_up_fast() -> void:
	for state: String in ["normal", "hover"]:
		if _is_fast:
			var box := LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD)
			var plain: StyleBox = %PauseButton.get_theme_stylebox(state)
			for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				box.set_content_margin(side, plain.get_margin(side))  # so the arrows stay the same size
			_fast_button.add_theme_stylebox_override(state, box)
		else:
			_fast_button.remove_theme_stylebox_override(state)
	for state: String in ["icon_normal_color", "icon_hover_color"]:
		if _is_fast:
			_fast_button.add_theme_color_override(state, LevelCard.GOLD)
		else:
			_fast_button.remove_theme_color_override(state)


func _set_up_map() -> void:
	_deals_made.add_sibling(_small_map)
	_small_map.pressed.connect(_open_map)
	add_child(_map_screen)
	_map_screen.closed.connect(func() -> void: _pause_screen.count_down_after(_level_up.build, _clock.text))


func _open_map() -> void:
	if not _may_pause() or _is_inside or _crossing > 0.0:
		return
	get_tree().paused = true
	_steering.release()
	_sounds.play(&"choose")
	_map_screen.begin(Places.find(_place).name, _explored.middle(), _things_found())


## A new night: nothing is known yet.
func _use_map() -> void:
	_explored = Explored.new(_map)
	_small_map.sheet.use(_explored)
	_map_screen.sheet.use(_explored)
	_visitors.explored = _explored


func _show_map() -> void:
	if _is_making_place or _is_inside:
		return
	_explored.look(_hero.place)
	_explored.work()
	if not _is_in_camp and Engine.get_process_frames() % MAP_EVERY == 0:
		_small_map.sheet.show_map(_hero.place, _things_found())


## Everything on the map: kind to places. What lies in the fog isn't there.
func _things_found() -> Dictionary[StringName, PackedVector2Array]:
	var found: Dictionary[StringName, PackedVector2Array] = {&"home": [Vector2(_map.start) + Vector2(0.5, 0.5)]}
	found[&"campfire"] = _seen_spots(Spots.CAMPFIRE)
	found[&"shrine"] = _seen_spots(Spots.SHRINE)
	if _dungeon.is_there() and _explored.sees(_dungeon.door()):
		found[&"dungeon"] = [_dungeon.door() + Vector2(0.0, -3.0)]
	found[&"treasure"] = _seen_treasures()
	found[&"chest"] = PackedVector2Array()
	for chest: Chests.Chest in _chests.lying:
		if chest.is_found and _is_out_here(chest.place):
			found[&"chest"].append(chest.place)
	for find: Finds.Find in _finds.lying:
		if _is_hidden_weapon(find) and _explored.sees(find.place):
			found[&"weapon"] = [find.place]
	if _anvil.is_there():
		found[&"anvil"] = [_anvil.place]
	var friend := _visitors.pointed_at()
	if friend != Vector2.INF and _knows_friend():
		found[&"visitor"] = [friend]
	var boss := _boss.find(_horde) if _boss != null else -1
	if boss >= 0:
		found[&"boss"] = [Vector2(_horde.x[boss], _horde.z[boss])]
	found[&"hero"] = [_hero.place]
	return found


func _seen_spots(kind: StringName) -> PackedVector2Array:
	var places := PackedVector2Array()
	for spot: Spots.Spot in _spots.all:
		if spot.kind == kind and not spot.is_used and _explored.sees(spot.place):
			places.append(spot.place)
	return places


func _seen_treasures() -> PackedVector2Array:
	var places := PackedVector2Array()
	for mark: TreasureMap.Mark in _treasure.marks:
		if mark.is_known or _explored.sees(mark.place):
			places.append(mark.place)
	return places


## Whoever walks along tells where they want to go, even through the fog.
func _knows_friend() -> bool:
	return _visitors.guest.is_following or _explored.sees(_visitors.guest.place)


## Not in the room of a dungeon.
func _is_out_here(place: Vector2) -> bool:
	return place.distance_to(_hero.place) < DungeonRoom.FAR_AWAY.x / 2.0


func _nearest_of(places: PackedVector2Array) -> PackedVector2Array:
	var nearest := PackedVector2Array()
	for place: Vector2 in places:
		if nearest.is_empty() or place.distance_to(_hero.place) < nearest[0].distance_to(_hero.place):
			nearest = [place]
	return nearest


func _set_up_pause() -> void:
	add_child(_pause_screen)
	add_child(_settings_screen)
	add_child(_online)
	add_child(_name_screen)
	add_child(_google_screen)
	add_child(_plant_screen)
	add_child(_goals_screen)
	add_child(_mail_screen)
	add_child(_daily_screen)
	add_child(_list_screen)  # over the card it opens from
	add_child(_friends_screen)
	add_child(_book_screen)
	add_child(_test_screen)
	add_child(_characters_screen)
	%PauseButton.pressed.connect(_pause)
	_pause_screen.counting.connect(func() -> void: _steering.process_mode = Node.PROCESS_MODE_ALWAYS)
	_pause_screen.went_on.connect(func() -> void:
		_end_pause()
		_last_frame_usec = 0)
	_pause_screen.wants_settings.connect(func() -> void:
		_settings_screen.can_delete = false
		_settings_screen.begin())
	_pause_screen.wants_recipes.connect(func() -> void:
		_sounds.play(&"choose")
		_book_screen.offset_bottom = 0.0  # no bar here
		_book_screen.begin())
	_book_screen.closed.connect(func() -> void:
		if not _is_in_camp:
			_pause_screen.open_again())
	_settings_screen.closed.connect(func() -> void:
		if not _is_in_camp:
			_pause_screen.open_again())
	_pause_screen.stopped.connect(func() -> void:
		_end_pause()
		_end_night(NightEnd.STOPPED, 0.0))


## Not while something else has stopped the game, or is about to.
func _pause() -> void:
	if not _may_pause():
		return
	get_tree().paused = true
	_steering.release()
	_pause_screen.begin(_level_up.build, _clock.text)


func _may_pause() -> bool:
	return not (_is_in_camp or _is_visiting or get_tree().paused or _health.left <= 0 or _level_up.is_busy())


func _end_pause() -> void:
	_pause_screen.stop()
	_steering.process_mode = Node.PROCESS_MODE_INHERIT
	get_tree().paused = false


## The phone's back button, or leaving the app.
func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_keep_purse()
			if _pause_screen.is_counting():
				_pause_screen.open_again()
			else:
				_pause()
			if what == NOTIFICATION_APPLICATION_PAUSED:
				_village_line.stop()
		NOTIFICATION_APPLICATION_RESUMED:
			if _is_visiting:
				_meet_others()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if _google_screen.visible:
				_google_screen.close()
			elif _name_screen.visible:
				_name_screen.close()
			elif _friends_screen.visible:
				_friends_screen.go_back()
			elif _plant_screen.visible:
				_plant_screen.close()
			elif _characters_screen.visible:
				_characters_screen.go_back()
			elif _mail_screen.visible:
				_mail_screen.go_back()
			elif _list_screen.visible:
				_list_screen.go_back()
			elif _daily_screen.visible:
				_daily_screen.close()
			elif _goals_screen.visible:
				_goals_screen.close()
			elif _book_screen.visible:
				_book_screen.close()
			elif _settings_screen.visible:
				_settings_screen.close()
			elif _map_screen.visible:
				_map_screen.close()
			elif _test_screen.visible:
				_test_screen.close()
			elif _is_in_camp:
				get_tree().quit()
			elif _hat_shop.visible:
				_hat_shop.close()
			elif _board_card.visible:
				_board_card.close()
			elif _winners_card.visible:
				_winners_card.close()
			elif _player_card.visible:
				_player_card.close()
			elif _is_visiting:
				_end_visit()
			elif _pause_screen.is_counting():
				_pause_screen.open_again()
			elif _pause_screen.visible:
				_pause_screen.count_down()
			else:
				_pause()


func _leave() -> void:
	_measure.stop()
	_leave_run()
	_go_to_camp()


func _set_up_menu() -> void:
	_menu.bar = _bar
	_set_up_visit()
	add_child(_bar)  # over the screens it opens
	move_child(_settings_screen, -1)
	move_child(_friends_screen, -1)
	move_child(_name_screen, -1)
	move_child(_google_screen, -1)
	_bar.picked.connect(_look_at)
	_menu.visibility_changed.connect(func() -> void: _bar.visible = _menu.visible)
	for screen: Control in _camp_screens().values():
		screen.connect(&"closed", func() -> void:
			_bar.visible = _menu.visible
			_bar.show_open(&""))
	add_child(_menu)
	move_child(_menu, _pause_screen.get_index())
	add_child(_clouds)
	add_child(_run_intro)
	_run_intro.covered.connect(func() -> void:
		if _is_rush_next:
			_begin_rush()
		else:
			_begin_run())
	_daily_screen.wants_to_rush.connect(_go_on_rush)
	_settings_screen.save_deleted.connect(_delete_save)
	_settings_screen.account_deleted.connect(func() -> void:
		Account.leave()
		_sounds.play(&"poof")
		_online.sync())
	_settings_screen.wants_name.connect(_name_screen.begin.bind(false))
	_name_screen.closed.connect(func() -> void:
		if _friends_screen.visible:
			_friends_screen.begin()
		elif _list_screen.visible:
			_list_screen.refresh()
		elif _is_visiting:
			_meet_others()
		elif not _name_screen.was_first():
			_settings_screen.begin())
	_settings_screen.wants_friends.connect(_friends_screen.begin)
	_list_screen.wants_friends.connect(_friends_screen.begin)
	_friends_screen.wants_name.connect(_name_screen.begin.bind(false))
	_friends_screen.closed.connect(func() -> void:
		if _list_screen.visible:
			_list_screen.refresh()
		elif _is_visiting:
			_board_card.begin()
		else:
			_settings_screen.begin())
	_mail_screen.answered.connect(_online.answer_friend)
	_mail_screen.gave.connect(_online.give_petal)
	_online.befriended.connect(_mail_screen.hear)
	_settings_screen.wants_google.connect(_sign_in.bind(false))
	_name_screen.wants_google.connect(_sign_in.bind(true))
	_google_screen.wants_name.connect(func() -> void: _name_screen.begin(_is_first_sign_in))
	_google_screen.closed.connect(func() -> void:
		_online.sync()
		if _list_screen.visible:
			_list_screen.refresh()
		elif not _is_first_sign_in:
			_settings_screen.begin()
		elif Account.name == "":
			_name_screen.begin(true))
	_list_screen.wants_name.connect(_name_screen.begin.bind(false))
	_list_screen.wants_google.connect(_sign_in.bind(false))
	_menu.wants_list.connect(func() -> void:
		var has_room := _menu.size.y >= CampBar.ROOM
		_sounds.play(&"choose")
		_bar.visible = has_room
		_list_screen.offset_bottom = -CampBar.HEIGHT if has_room else 0.0
		_list_screen.begin(Ranks.night_list(_place)))
	_list_screen.closed.connect(func() -> void:
		if not _daily_screen.visible:
			_bar.visible = _menu.visible and not _is_visiting
		if _is_visiting:
			_board_card.begin())
	_daily_screen.wants_list.connect(func(is_rush: bool) -> void:
		_sounds.play(&"choose")
		_list_screen.offset_bottom = _daily_screen.offset_bottom
		_list_screen.begin(Ranks.RUSH if is_rush else Ranks.DAILY))
	_daily_screen.closed.connect(_list_screen.hide)
	_online.settled.connect(func(_result: Online.Result) -> void: _ask_name())
	_online.won.connect(func() -> void:
		_menu.show_mail()
		_mail_screen.refresh())
	_online.settled.connect(func(result: Online.Result) -> void:
		if _place_path != "" and _night_end.is_on() and result == Online.Result.DONE:
			_online.look_at(_place_path))
	_online.listed.connect(func(path: String, list: Dictionary) -> void:
		if path == _place_path and list.get("you") is Dictionary:
			_night_end.show_place(Ranks.read_line(list.you).place, path.begins_with(Ranks.DAILY))
		_place_path = "")
	_daily_screen.wants_to_run.connect(_go_on_run)
	move_child(_clouds, _menu.get_index())
	_menu.wants_to_play.connect(_set_out)
	_menu.wants_to_travel.connect(_fly)
	_menu.wants_settings.connect(func() -> void:
		_settings_screen.can_delete = true
		_settings_screen.begin())
	_characters_screen.changed.connect(_menu.show_gold)
	_characters_screen.dressed.connect(func() -> void:
		_change_clothes()
		_bar.refresh())
	_characters_screen.chosen.connect(func() -> void:
		_visitor_view.puff(_hero.place)
		_sounds.play(&"poof")
		_use_character())
	_menu.wants_goals.connect(_look_at.bind(CampBar.GOALS))
	_goals_screen.closed.connect(_menu.show_mail)  # it may be past midnight
	_menu.wants_mail.connect(_look_at.bind(CampBar.MAIL))
	_mail_screen.changed.connect(func() -> void:
		_menu.show_gold()
		_menu.show_mail())
	_plant_screen.changed.connect(_use_plant)
	_plant_screen.changed.connect(_menu.show_gold)
	_plant_screen.closed.connect(_menu.show_gold)
	_menu.tests_switched.connect(func() -> void:
		Memory.start_afresh()  # so the hints and the first night can be seen again
		if Characters.tried != &"":
			Characters.tried = &""
			_use_character()
		_show_tests()
		_menu.show_place(_place)
		_clouds.part = 0.0 if Places.is_open(_place) else Clouds.LOCKED
		_sounds.play(&"power" if Settings.tests else &"poof"))


func _camp_screens() -> Dictionary[StringName, Control]:
	return {CampBar.HEROES: _characters_screen, CampBar.PLANT: _plant_screen, CampBar.GOALS: _goals_screen,
			CampBar.RECIPES: _book_screen, CampBar.MAIL: _mail_screen, CampBar.DAILY: _daily_screen}


## From the bar at the campfire: opens it instead of what is open now. What is open already closes.
func _look_at(what: StringName) -> void:
	_list_screen.hide()
	var before := _bar.open
	var screens := _camp_screens()
	_sounds.play(&"choose")
	if before != &"":
		screens[before].call(&"close")
	if before == what:
		return
	var has_room := _menu.size.y >= CampBar.ROOM
	_bar.visible = has_room
	screens[what].offset_bottom = -CampBar.HEIGHT if has_room else 0.0
	screens[what].call(&"begin")
	_bar.show_open(what)


## The version, the numbers and the test buttons.
func _show_tests() -> void:
	_version.text = GameVersion.text() if Settings.tests else ""
	_stats_label.visible = Settings.tests
	%TestsButton.visible = Settings.tests


## The menu: a new world, and the garlic sits at its fire.
## Only when the game has just been opened.
func _begin_sky() -> void:
	_layout.settle_near(SKY_SEES)  # still in the dark; the rest waits until the camera stands still
	_sky = NightSky.new(_screen.world_size())
	add_child(_sky)
	_sky.position = _screen.position  # over the world's picture, pixel for pixel
	_sky.size = _screen.size
	_camera.look_up(_sky.looks_up())
	move_child(_sky, _menu.get_index())  # the menu's dark curtain opens on it
	_sky.began.connect(_menu.lift_curtain)
	_sky.landed.connect(_menu.come_in)
	_sky.tree_exited.connect(func() -> void:
		_sky = null
		_camera.look_up(0.0)
		_land.extra_above = CAMP_FURTHER if _is_in_camp else 0.0
		_ask_name())


## The next world will be one of this place.
func _travel(place: StringName) -> void:
	place = Places.find(place).id
	if place != _place:
		_place = place
		_map.travel(PLACE % place)


func _go_to_camp(has_sky: bool = false) -> void:
	_sit_down()
	_warm_up()
	_clouds.use(true)
	_clouds.part = 0.0 if Places.is_open(_place) else Clouds.LOCKED
	if not has_sky:
		_land.extra_above = CAMP_FURTHER
	_menu.open(has_sky)
	_menu.show_place(_place)
	Account.add_old()
	_online.sync()  # and then _ask_name


## is_first: from the first question for a name, instead of the settings.
func _sign_in(is_first: bool) -> void:
	_is_first_sign_in = is_first
	_google_screen.begin()


## Once, at the fire. And again when the server didn't allow the name.
func _ask_name() -> void:
	if Account.needs_name() and _may_fly():
		_name_screen.begin(true)


## A swipe, or an arrow: to the fire of the place on that side.
func _fly(step: int) -> void:
	var to := Places.beside(_place, step)
	if to == null or not _may_fly():
		return
	_journey = Journey.new(_screen.world_size(), Places.find(_place), to, _clouds)
	add_child(_journey)
	_journey.position = _screen.position
	_journey.size = _screen.size
	move_child(_journey, _clouds.get_index())
	_gate.visible = to.is_underground != _map.is_underground()
	_menu.go_away()
	_sounds.play(&"swing", 0.5)
	_journey.covered.connect(func() -> void:
		_gate.hide()
		_travel(to.id)
		_sit_down(true)
		_is_making_place = true)
	_journey.landed.connect(_bring_menu)
	_journey.arrived.connect(func() -> void:
		_journey = null
		_land.extra_above = CAMP_FURTHER)


func _bring_menu() -> void:
	_menu.show_gold()
	_menu.show_goal()
	_menu.show_mail()
	_menu.show_hard()
	_menu.show_place(_place)
	_menu.come_in()


func _may_fly() -> bool:
	for screen: Control in [_google_screen, _name_screen, _friends_screen, _list_screen, _settings_screen, _plant_screen, _goals_screen, _book_screen, _characters_screen, _mail_screen, _daily_screen]:
		if screen.visible:
			return false
	return _is_in_camp and _hop_left <= 0.0 and _journey == null and _sky == null and not _run_intro.visible


## Behind the clouds, a part per frame.
func _make_place() -> void:
	_land.extra_above = CAMP_FURTHER
	if _layout.has_near(SKY_SEES):
		_layout.work(BUILD_WORK)
	elif _land.finish(_hero.place, BUILD_WORK):
		_is_making_place = false
		_journey.is_ready = true


## At the fire of this place, in a new world. in_parts: the land comes later (_make_place).
func _sit_down(in_parts: bool = false) -> void:
	_waves = null
	_start_over(in_parts)
	_is_in_camp = true
	Memory.go_to(_place)
	_gate.stand(_hero.place)
	if in_parts:
		_arsenal.hide()
		_pointers.hide()
		$Margin.hide()
	_camp.friends = Memory.met
	_breakables.tick(_horde, _hero.place)  # they stand there before the night begins
	_camera_shift = _camera_at_camp()
	_light = _wanted_light()
	_hero.look(1.0)
	_hop_left = 0.0


## Draws once what the night begins with, behind the dark curtain: the first time takes long.
func _warm_up() -> void:
	var sample := Dungeon.sample(_map, _hero.place)
	_dungeon_view.use(sample)
	_room_view.use(sample)
	_room_view.show()
	_wave_text.say("Wave 123 of 456 Beaten!")
	_soul_view.warm_up(_hero.place)
	_hunt_view.warm_up(_hero.place)
	_wisp_view.warm_up(_hero.place)
	sample.fight.coming.append(DungeonFight.Coming.new())
	sample.fight.coming[0].place = _hero.place
	_level_up.warm_up()
	for frame: int in 3:
		await get_tree().process_frame
	_level_up.end_warm_up()
	_wave_text.stop()
	_dungeon_view.use(_dungeon if _dungeon.is_there() else null)
	if _dungeon.is_there():  # the sample was in its place
		_room_view.use(_dungeon)
	_room_view.visible = _is_inside
	if _is_in_camp and _hop_left <= 0.0:
		_arsenal.hide()
		_pointers.hide()
		$Margin.hide()


func _sit(delta: float) -> void:
	if _hop_left <= 0.0:
		_hero.lift(Camp.SEAT_HEIGHT)
		_hero.look(_camp.side_of_friend())
		return
	_hop_left = maxf(0.0, _hop_left - delta)
	var part := 1.0 - _hop_left / HOP_SECONDS
	_hero.place = _camp.start + SET_OUT * part
	_hero.lift(lerpf(Camp.SEAT_HEIGHT, 0.0, part) + 4.0 * part * (1.0 - part) * HOP_HEIGHT)
	if _hop_left > 0.0:
		return
	_hero.lift(0.0)
	_sounds.play(&"land")
	_is_in_camp = false
	_set_out_left = SET_OUT_SECONDS
	if _place == Places.VILLAGE:
		_begin_visit()
		return
	_arsenal.show()
	_pointers.show()
	_send_waves()
	$Margin.show()
	$Margin.modulate.a = 0.0
	create_tween().tween_property($Margin, "modulate:a", 1.0, 0.5)


func _camera_at_camp() -> Vector3:
	return CAMERA_AT_BIG_FIRE if _place == Places.VILLAGE else CAMERA_AT_CAMP


## A walk through the village: nobody to fight, and nothing counts.
func _begin_visit() -> void:
	_is_visiting = true
	_visit_bar.begin()
	_others.begin()
	_online.look_for_winners()
	_show_winner()
	_meet_others()
	if not Memory.visit(Daily.date(), VISIT_PETALS):
		return
	var news := Goals.Goal.new()
	news.heading = "Welcome!"
	news.text = "A petal for your first visit today"
	news.icon = "goals/petal"
	news.petals = VISIT_PETALS
	_goal_banner.tell([news] as Array[Goals.Goal])


## Back to the stump by the big fire. The camera glides there: the village stays as it is.
func _end_visit() -> void:
	if not _is_visiting:
		return
	_stop_visit()
	_online.look_for_friends()  # somebody may have asked you
	_goal_banner.stop()
	_steering.release()
	_sounds.play(&"poof")
	_visitor_view.puff(_hero.place)
	var from := _hero.foot() + _camera_shift
	_hero.start_over()
	_camera_shift = from - _hero.foot()
	_set_out_left = 0.0
	_is_in_camp = true
	_hero.look(1.0)
	_menu.show()
	_bring_menu()


func _set_up_visit() -> void:
	_name_tags = NameTags.new(_others, _camera, _screen)
	add_child(_name_tags)
	add_child(_visit_bar)
	_player_card = PlayerCard.new(_sounds, _online)
	add_child(_player_card)
	add_child(_board_card)
	add_child(_winners_card)
	add_child(_hat_shop)
	_hat_shop.dressed.connect(func(_one: Characters.Character) -> void:
		_change_clothes()
		_bar.refresh())
	_hat_shop.closed.connect(func() -> void:
		_menu.show_gold()
		if _is_visiting and _village_line.look != Wardrobe.key_of(Characters.current()):
			_meet_others())  # so they see it too
	_village_line.kicked.connect(_hear_kick)
	_visit_bar.acted.connect(_do_something)
	_board_card.chosen.connect(func(list: String) -> void:
		_sounds.play(&"choose")
		_board_card.close()
		_list_screen.offset_bottom = 0.0
		_list_screen.begin(list))
	_board_card.wants_friends.connect(func() -> void:
		_sounds.play(&"choose")
		_board_card.close()
		_friends_screen.begin())
	_village_line.burned.connect(_hear_log)
	_village_view.landed.connect(func() -> void: _sounds.play(&"fire", 0.8))
	_village_view.grew.connect(_celebrate_fire)
	_online.crowned.connect(_show_winner)
	add_child(_village_line)
	_visit_bar.left.connect(_end_visit)
	_visit_bar.wants_name.connect(_name_screen.begin.bind(false))
	_visit_bar.showed.connect(_show_emote)
	_village_line.changed.connect(func() -> void: _visit_bar.show_state(_village_line))
	_village_line.came.connect(_others.come)
	_village_line.went.connect(func(number: int) -> void:
		_player_card.forget(number)
		_others.leave(number))
	_village_line.showed.connect(_others.show_emote)
	_online.settled.connect(func(_result: Online.Result) -> void:
		if _is_visiting and _village_line.state == VillageLine.State.OFF and Account.sent != "":
			_meet_others())
	_steering.tapped.connect(_tap_player)


## With a name, and with internet.
func _meet_others() -> void:
	if Account.name != "" and Account.name != Account.sent:
		_online.sync()  # and then again
	_village_line.begin(_online.server, Wardrobe.key_of(Characters.current()))
	_visit_bar.show_state(_village_line)


func _stop_visit() -> void:
	_is_visiting = false
	_village_line.stop()
	_others.clear()
	_player_card.close()
	_board_card.close()
	_winners_card.close()
	_nearby = &""
	_hat_shop.hide()
	_wave_text.stop()
	_log_left = 0.0
	_visit_bar.show_action("")
	_visit_bar.hide()
	_answer_left = 0.0


func _visit(delta: float) -> void:
	_village_line.walk(_hero.place, delta)
	_visit_bar.show_state(_village_line)
	var is_walking := not _hero.heading.is_zero_approx()
	if is_walking and _visit_bar.are_emotes_open():
		_visit_bar.open_emotes(false)
	var own := _others.own
	var dances := own != null and own.emote == Emotes.DANCE and not is_walking
	_hero.lift(Emotes.hop(own.age) if dances else 0.0)
	if dances:
		_hero.look(-1.0 if Emotes.looks_left(own.age) else 1.0)
	if _answer_left > 0.0:
		_answer_left -= delta
		var friend := _villagers.nearest(_hero.place, ANSWERS_WITHIN)
		if _answer_left <= 0.0 and friend != null:
			_others.show_bubble(friend, _answer)
	_others.show_others(_hero.place, delta)


	if _ball != null:
		_play_ball(delta)
	_log_left = maxf(0.0, _log_left - delta)
	_nearby = _what_is_near()
	_visit_bar.show_action({VillageView.FIRE: "Throw wood", VillageView.STATUE: "The statue", VillageView.BOARD: "The lists", VillageView.HATS: "Hat shop"}.get(_nearby, ""),
			_nearby != VillageView.FIRE or _log_left <= 0.0)


func _what_is_near() -> StringName:
	var places: Dictionary[StringName, Vector2] = {VillageView.FIRE: _village_view.fire, VillageView.STATUE: _village_view.statue, VillageView.BOARD: _village_view.board, VillageView.HATS: _village_view.hats}
	var found := &""
	var nearest := 1.0  # as a part of how near you have to be
	for what: StringName in places:
		var part := _hero.place.distance_to(places[what]) / NEAR_THINGS[what]
		if part < nearest:
			nearest = part
			found = what
	return found


func _do_something() -> void:
	match _nearby:
		VillageView.FIRE when _log_left <= 0.0:
			_log_left = LOG_WAIT
			_sounds.play(&"swing", 0.8)
			_sounds.buzz(15)
			_hero.look(_village_view.fire.x - _hero.place.x)
			_own_log = _village_view.throw_log(_hero.place)
			_village_line.throw_log()
		VillageView.STATUE:
			_sounds.play(&"choose")
			_winners_card.begin(Winners.all)
		VillageView.BOARD:
			_sounds.play(&"choose")
			_board_card.begin()
		VillageView.HATS:
			_sounds.play(&"hello")
			_steering.release()
			_hat_shop.begin_shop(Characters.current())


## You walk into it. Harder when you come straight at it.
func _play_ball(delta: float) -> void:
	_ball.tick(delta)
	_ball_view.show_ball(_ball)
	_kick_left = maxf(0.0, _kick_left - delta)
	var way := _ball.place - _hero.place
	if _kick_left > 0.0 or _ball.height > 1.0 or way.length() > KICK_REACH or _hero.heading.length() < 0.2 or way.dot(_hero.heading) < 0.0:
		return
	_kick_left = KICK_WAIT
	var speed := (_hero.heading.normalized() + way.normalized() * 0.6).normalized() * KICK * _hero.heading.length()
	var from := _ball.place
	_ball.kick(from, speed, maxi(0, _village_line.you))
	_village_line.kick(from, speed)
	_sounds.play(&"land", 1.4)
	_sounds.buzz(10)


## The server tells every kick in the same order to everybody. Yours is on its way already, unless somebody else was
## quicker.
func _hear_kick(number: int, from: Vector2, speed: Vector2, ago: float) -> void:
	if _ball == null or number == _village_line.you and _ball.kicker == number:
		return
	_ball.kick(from, speed, number)
	if ago > 0.0:
		_ball.scored.disconnect(_cheer)  # that was before you came
		_ball.tick(minf(ago, Ball.LONELY))
		_ball.scored.connect(_cheer)
	elif _hero.place.distance_to(from) < 8.0:
		_sounds.play(&"land", 1.4)


func _cheer() -> void:
	if not _is_visiting:
		return
	var who := "" if _ball.kicker in [0, _village_line.you] else _others.all[_ball.kicker].guest.name if _others.all.has(_ball.kicker) else ""
	_sounds.play(&"prize")
	_visitor_view.puff(_ball.home)
	_wave_text.say("Goal!" if who == "" else "Goal!\n" + who, LevelCard.GOLD)


## number: who threw it. Yours is in the air already.
func _hear_log(number: int, heat: float) -> void:
	if number == _village_line.you and _own_log != null and _village_view.is_flying(_own_log):
		_own_log.heat = heat
	elif number == 0 or number == _village_line.you or not _others.all.has(number):
		_village_view.set_heat(heat)
	else:
		_village_view.throw_log(_others.all[number].place, heat)


func _celebrate_fire() -> void:
	if not _is_visiting:
		return
	_sounds.play(&"brighter")
	if _village_view.stage() < VillageView.PEAK:
		return
	_sounds.play(&"jackpot")
	_sounds.buzz(60)
	var news := Goals.Goal.new()
	news.heading = "What a fire!"
	news.text = "It can't get any higher than this"
	news.icon = "village/log_0"
	_goal_banner.tell([news] as Array[Goals.Goal])


func _show_winner() -> void:
	var winner := Winners.today()
	_village_view.show_statue()
	_name_tags.statue = _village_view.over_statue()
	_name_tags.statue_name = winner.name if winner != null else ""


func _show_emote(emote: int) -> void:
	_sounds.play(&"choose")
	_others.show_own(emote)
	_village_line.show_emote(emote)
	_answer = emote
	_answer_left = ANSWER_SECONDS


func _tap_player(at: Vector2) -> void:
	if not _is_visiting or _player_card.visible or _hat_shop.visible or _board_card.visible or _winners_card.visible or _name_screen.visible:
		return
	var pixels := Vector2(_screen.world_size())
	var other := _others.find_at((at - _screen.position) / _screen.size * pixels, _camera, pixels.y)
	if other != null:
		_sounds.play(&"choose")
		_player_card.begin(other.guest)


func _show_plant(delta: float) -> void:
	_camp.is_lit = Places.is_open(_place) and BossRush.now == null and _place != Places.VILLAGE
	_village_view.show_village(delta)
	_villagers.show_villagers(_hero.place, _is_visiting, delta)
	if _is_visiting:
		_visit(delta)
	if not _camp.is_lit:  # nobody has made a fire here yet
		for view: Node3D in [_plant_view, _board_view, _book_view, _crowd_view]:
			view.hide()
		return
	_plant_view.visible = _camp.visible
	_board_view.visible = _camp.visible
	_book_view.visible = _camp.visible
	_crowd_view.visible = _camp.visible
	if not _plant_view.visible:
		return
	_plant_view.show_plant()
	_board_view.show_board()
	_book_view.show_book()
	_crowd_view.show_crowd(delta)


## Play: the garlic hops off its stump and walks out of the light, into the night.
func _set_out() -> void:
	if not _is_in_camp or _hop_left > 0.0 or _journey != null or _run_intro.visible or not Places.is_open(_place):
		return
	_land.extra_above = 0.0
	_steering.release()
	_menu.close()
	_sounds.play(&"choose")
	_sounds.buzz(20)
	_hop_left = HOP_SECONDS
	_hero.look(SET_OUT.x)


func _way_to_walk(delta: float) -> Vector2:
	var way := _steering.direction()
	if _set_out_left <= 0.0:
		return way
	_set_out_left -= delta
	if _steering.is_held() or not way.is_zero_approx():
		_set_out_left = 0.0
		return way
	return SET_OUT


func _build_world() -> void:
	var world := Node3D.new()
	_land = Land.new(_map, _camera)
	world.add_child(_land)
	_hero = Hero.new(_map)
	_hero.stepped.connect(func() -> void: _sounds.play(&"clank", randf_range(0.92, 1.08)))
	world.add_child(_hero)
	world.add_child(_gate)
	var kinds := EnemyKind.load_all()
	_horde = Horde.new(kinds, _map, LUCK_SEED)
	_horde_kinds = kinds
	_candle = EnemyKind.find(kinds, Dungeon.CANDLE)
	_candle_health = kinds[_candle].health
	_horde_view = HordeView.new(_horde, kinds, HordeMeasure.SIZES.max())
	world.add_child(_horde_view)
	world.add_child(_clove_view)
	world.add_child(_coin_view)
	world.add_child(_chest_view)
	world.add_child(_find_view)
	world.add_child(_treasure_view)
	world.add_child(_treasure_view.circle)
	world.add_child(_visitor_view)
	world.add_child(_spot_view.circles)
	world.add_child(_spot_view)
	world.add_child(_camp)
	world.add_child(_plant_view)
	world.add_child(_board_view)
	world.add_child(_book_view)
	world.add_child(_crowd_view)
	world.add_child(_village_view)
	world.add_child(_villagers)
	world.add_child(_others)
	world.add_child(_ball_view)
	world.add_child(_dungeon_view)
	world.add_child(_room_view)
	world.add_child(_eat_show)
	world.add_child(_sparkles)
	_eat_show.bitten.connect(_bite)
	world.add_child(_bomb_ring)
	_bomb_ring.warm_up(_hero.foot())
	world.add_child(_root_view)
	world.add_child(_mine_view)
	world.add_child(_marsh_view)
	world.add_child(_wisp_view)
	world.add_child(_soil_view)
	world.add_child(_soul_view)
	world.add_child(_bat_view)
	world.add_child(_hunt_view)
	world.add_child(_anvil)
	world.add_child(_root_view.red_spots)
	world.add_child(_bat_view.on_ground)
	world.add_child(_toad_view)
	world.add_child(_sun_view)
	_sun_view.use(null)
	world.add_child(_arsenal)
	_arsenal.struck.connect(func(sound: StringName) -> void: _sounds.play(sound, randf_range(0.9, 1.1)))
	_arsenal.healed.connect(func(health: int) -> void: _health.heal(health))
	_level_up.add_to_world(world, _hero, _horde)
	world.add_child(_camera)
	var looks: Array[Texture2D] = []
	for kind: EnemyKind in kinds:
		looks.append(load(HordeView.ART + kind.last_picture() + ".png"))
	for one: Characters.Character in Characters.all:
		_hero_looks[one.id] = looks.size()
		looks.append(Dress.picture(one))
	var lantern_look := looks.size()
	looks.append(load(LanternView.PICTURE))
	_bursts = Bursts.new(looks)
	world.add_child(_bursts)
	_boss_fall = BossFall.new(_bursts, looks)
	world.add_child(_boss_fall)
	_lantern_view = LanternView.new(_bursts, lantern_look)
	world.add_child(_lantern_view)
	world.add_child(_health_bar)
	world.add_child(_numbers)
	world.add_child(_flock_warning)
	world.add_child(_pointers)
	_horde.hurt.connect(_numbers.add)
	_horde.hurt_double.connect(_numbers.add_double)
	_horde.leaps.leapt.connect(func(at: Vector2) -> void:
		if at.distance_to(_hero.place) < CROAKS_WITHIN and _since_croak > CROAK_AGAIN:
			_since_croak = 0.0
			_sounds.play(&"croak", randf_range(0.85, 1.15)))
	_horde.spores.burst.connect(func(at: Vector2) -> void:
		if at.distance_to(_hero.place) < CROAKS_WITHIN:
			_sounds.play(&"spores", randf_range(0.9, 1.1)))
	_horde.hit_by.connect(func(weapon: StringName, damage: int) -> void: _tally.add(weapon, damage))
	_horde.died.connect(func(place: Vector2, kind: int) -> void:
		if kinds[kind].stands():
			_break(place, kind)
			if kinds[kind].id in [&"pumpkin", &"crate"]:
				_count_goal(&"broken")
			return
		_killed += 1
		_count_goal(&"killed")
		if kinds[kind].is_boss:
			_count_goal(kinds[kind].id)
		if kinds[kind].id == Grove.AWAKE:
			_bursts.crumble(place, kind)
			_sounds.play(&"boss_falls", 1.6)
		elif not kinds[kind].is_boss:
			_bursts.add_dead(place, kind, kinds[kind].size)
		if _waves != null and not kinds[kind].is_boss and _level_up.build.level_of(Finds.GRAVE_CANDLE) > 0:
			_hunt.has_died(place, _waves.health_of(kind))
		if kinds[kind].cloves > 0:
			if kinds[kind].swims and not _is_inside:  # never out of reach in deep water
				place = _map.nearest_walkable(place)
			_cloves.drop(place, kinds[kind].cloves, _hero.place)
		if kinds[kind].has_chest:
			_chests.drop(_map.nearest_walkable(place))
		if _boss != null and kind == _boss.kind:
			_end_boss(place))
	_screen.add_world(world)


func _fit(pixels: Vector2i) -> void:
	_clouds.fit(pixels)
	_small_map.fit(_screen.size.x / _screen.world_size().x)
	_camera.fit(pixels)
	_horde.set_view(_camera.half_width(), _camera.widening(), _camera.sight_below(), _camera.sight_above())


func _move_horde(delta: float) -> void:
	_since_dug += delta
	_since_croak += delta
	var started := Time.get_ticks_usec()
	_tick_time = minf(_tick_time + delta, Horde.TICK * MOST_TICKS * _pace())
	while _tick_time >= Horde.TICK:
		_tick_time -= Horde.TICK
		if _waves != null:
			if _is_inside:
				_waves.seconds += Horde.TICK  # the night goes on out there
			else:
				_waves.tick(_horde, _hero.place, _hero.heading)
				_breakables.tick(_horde, _hero.place)
				_tick_grove()
				if _carts != null:
					_cart_damage = _carts.tick(_horde, _hero.place)
		_horde.tick(_hero.place, _hero.heading)
		_hero.slowed = _horde.webs.hero_part() * (WADES if _map.is_shallow(floori(_hero.place.x), floori(_hero.place.y)) else 1.0)
		if _health.left > 0 and not _is_visiting:
			_charm_work.tick(_level_up.build, _horde, _hero.place, _health.part())
			_arsenal.tick(_horde, _hero.place)
			if _hunt.tick(_horde, _hero.place) > 0:
				_sounds.play(&"poof", randf_range(1.5, 1.8))
			_touch_hero()
		_watch_goals()
		_gather(_cloves.tick(_hero.place, _level_up.build.boost(&"pickup")))
		_earn(_coins.tick(_hero.place, _level_up.build.boost(&"pickup")))
		if _bomb != null and _bomb.tick(_horde, _hero.place):
			_bomb = null
		_shine()
		_look_for_rush()
		_look_for_boss()
		_look_for_dawn()
		_look_for_finds()
		_look_for_visitors()
		_look_for_wisps()
		_look_for_spots()
		_look_for_treasure()
		_look_for_chest()
		_look_for_anvil()
		_look_for_doors()
		if get_tree().paused or _crossing > 0.0:  # a show has begun
			break
	if _run_is_won and BossRush.now != null:
		_end_rush_boss()
	elif _run_is_won:
		_win_run()
	var moved := Time.get_ticks_usec()
	_clock.text = _waves.clock_text() if _waves != null else ""
	if _waves != null and _waves.seconds - _purse_kept_at > KEEP_PURSE_EVERY:
		_keep_purse()
	_horde_view.show_horde(_tick_time / Horde.TICK, _hero.place.x)
	_clove_view.show_cloves(_tick_time / Horde.TICK)
	_coin_view.show_cloves(_tick_time / Horde.TICK)
	_bomb_ring.show_bomb(_bomb, _tick_time / Horde.TICK)
	_gold.text = str(_level_up.build.gold)
	_chest_view.show_chests()
	_find_view.show_finds()
	_treasure_view.show_treasure(delta)
	_visitor_view.show_visitors(delta)
	_spot_view.show_spots(_hero.foot(), delta)
	_dungeon_view.show_dungeon(_hero.place, delta)
	_room_view.show_room(delta)
	_camp.show_camp(_hero.place, _camera.half_width(), delta)
	_show_plant(delta)
	_power_line.show_power(_spots.power, _spots.power_left)
	_shine_fire()
	_flock_warning.follow(_hero.foot())
	_root_view.show_roots()
	_soil_view.show_soil(_waves.diggers if _waves != null and not _is_inside else null, _horde.burrows, _tick_time / Horde.TICK)
	if _carts != null:
		_carts.look_at_next(_hero.place)
	_mine_view.show_mine(_carts, _horde, _kinds, _hero.place, _tick_time / Horde.TICK)
	_wisp_view.show_wisps(_wisps if not _is_inside else null, _tick_time / Horde.TICK, delta)
	_marsh_view.show_marsh(_horde, _kinds, _hero.place)
	_show_gravekeeper(delta)
	_show_giant_bat()
	_toad_view.show_toad(_boss as GiantToad)
	_hunt_view.show_souls(_hunt.souls, _tick_time / Horde.TICK)
	_point()
	if _health.left > 0:
		_eat_show.show_eating(_hero.foot(), delta)
		_sparkles.show_sparkles(_hero.foot(), delta)
	# The health is there at once, but the bar fills bite by bite.
	var to_come := _eat_show.left_to_eat() * _eaten / _health.most
	_health_bar.show_health(_hero.foot(), minf(_health.part(), maxf(0.02, _health.part() - to_come)), delta)
	_arsenal.show_weapons(_hero.foot(), _tick_time / Horde.TICK)
	var shown := Time.get_ticks_usec()
	_add_part(&"move", (moved - started) / 1000.0)
	_add_part(&"place", (shown - moved) / 1000.0)


func _tick_grove() -> void:
	if _grove == null:
		_grove_damage = 0
		return
	_grove_damage = _grove.tick(_horde, _hero.place, _hero.heading, _waves, _waves.is_usual(_horde) and not _is_dawn)
	_root_view.others = _grove.roots


func _make_grove() -> void:
	_root_view.others = []
	_grove = null
	if _waves.treants.is_empty():  # no trees here
		return
	_grove = Grove.new(_waves.treants, EnemyKind.load_all(), _map, randi())
	_grove.woke.connect(func(_at: Vector2) -> void:
		_sounds.play(&"boss", 1.5)
		_sounds.buzz(50)
		_shake.start(1.5, 0.25))
	_grove.warned.connect(func() -> void: _sounds.play(&"rumble", randf_range(1.2, 1.35)))
	_grove.burst.connect(func() -> void: _sounds.play(&"roots", randf_range(1.1, 1.3)))


## Slimes hurt by touching. Not in a test crowd: there the hero has to stay for the measuring.
func _touch_hero() -> void:
	_health.tick()
	if _test_tools.never_hurt:
		_health.keep_safe(0.2)
	var roots := _boss.tick(_horde, _hero.place) if _boss != null else 0  # also while nothing can hurt
	roots = maxi(roots, _grove_damage)
	_grove_damage = 0
	roots = maxi(roots, _cart_damage)
	_cart_damage = 0
	if _waves == null or _health.is_safe() or _level_up.is_busy() or _night_end.is_on():
		return
	var before := _health.left
	var damage := maxi(roots, _horde.touch_damage(_hero.place)) * _level_up.build.boost(&"harm") * _waves.damage_part()
	if roundi(damage) > 0 and _arsenal.block():
		_health.keep_safe(Health.SAFE_SECONDS)
		_horde.push_back(_hero.place, HIT_PUSH_REACH, HIT_PUSH)
		_hero.blink(Health.SAFE_SECONDS)
		_sounds.play(&"shield")
		_sounds.buzz(20)
		return
	if not _health.hurt(roundi(damage)):
		return
	_horde.push_back(_hero.place, HIT_PUSH_REACH, HIT_PUSH)
	_hero.blink(Health.SAFE_SECONDS)
	_sounds.buzz(40)
	_hurt_edge.hit(float(before - _health.left) / _health.most)
	if _health.left > 0:
		_shake.start(3.0, 0.25)
		_freeze_left = FREEZE_SECONDS
		_hero.flash()
		_sounds.play(&"hurt")
		return
	_shake.start(4.0, 0.4)
	if _lives_left > 0:
		_get_up()
		return
	if _boss != null:
		_boss.stop()
	_eat_show.stop()
	_sparkles.stop()
	_hero.hide()
	_arsenal.hide()
	_bursts.add_dead(_hero.place, _hero_looks[Characters.current().id])
	_sounds.play(&"fall")
	_steering.release()
	if _waves.seconds < 60.0:
		_count_goal(&"fell_early")
	_end_night(NightEnd.FELL_AFTER_DAWN if _has_won else NightEnd.HELD_OUT)


func _end_night(title: String, wait: float = NightEnd.FALL_SECONDS) -> void:
	_hint_view.modulate.a = 0.0
	var night := Night.new()
	night.seconds = _waves.seconds if _waves != null else 0.0
	night.level = _level_up.build.level
	night.killed = _killed
	night.gold = _level_up.build.gold
	night.is_hard = _waves != null and _waves.is_hard
	var counts := _waves != null and not _is_test_night
	if DailyRun.now != null:
		if _run_result == null:  # not won
			_run_result = DailyRun.finish(_killed, -1.0, counts)
		night.killed = _killed
	_night_end.use_run(_run_result)
	if BossRush.now != null and _rush_result == null:  # not won
		_rush_result = BossRush.now.finish(night.seconds, counts)
	_night_end.use_rush(_rush_result)
	var best := Memory.best_in(_place)
	var saved := Memory.gold
	if counts:
		if DailyRun.now == null and BossRush.now == null:
			Memory.remember_night(night, Characters.current().id, _place)
			Ranks.add_night(_place, night)
		elif DailyRun.now != null:
			saved -= _run_result.gold  # that was added right away
		Memory.add_gold(night.gold)
		Goals.keep()
		Daily.keep()
		saved -= Goals.gold_of(Goals.tonight + Daily.tonight) + Recipes.GOLD * Recipes.tonight.size()  # that was added right away
	_goal_banner.stop()
	_night_end.use_gold(saved, Memory.gold)
	_night_end.use_goals(Goals.tonight + Daily.tonight)
	var is_in_list := counts and Account.is_on and Account.name != ""
	_place_path = "" if not is_in_list else Ranks.path_now(
			Ranks.DAILY if DailyRun.now != null else Ranks.RUSH if BossRush.now != null else Ranks.night_list(_place))
	_night_end.waits_for_place = is_in_list
	_night_end.begin(night, best, counts, _level_up.build, _tally, title, wait)
	_online.sync()  # a new score for the lists


## From the plant: the hero goes on with half the health, and everyone is pushed far away.
func _get_up() -> void:
	_lives_left -= 1
	_health.left = ceili(_health.most * SECOND_LIFE)
	_eat_show.stop()
	_level_up.go_on()  # slowly, with the ring of light
	_horde.push_back(_hero.place, SECOND_REACH, SECOND_PUSH)
	_health.keep_safe(SECOND_SAFE)
	_hero.blink(SECOND_SAFE)
	_hero.show_healing()
	_sparkles.begin()
	_health_bar.light_up()
	_wave_text.say("Second Life!", LevelCard.GOLD)
	_sounds.play(&"evolve")
	_sounds.buzz(120)


## From the plant: a weapon to begin with, once the garlic has walked out of the light.
func _look_for_second_weapon() -> void:
	if not _picks_weapon or _waves == null or _waves.seconds < SECOND_WEAPON_AT or _set_out_left > 0.0 or not _is_free():
		return
	_picks_weapon = false
	_level_up.offer_weapon()


## So the gold of this night isn't lost when the app is closed halfway.
func _keep_purse() -> void:
	if _waves == null or _is_in_camp or _health.left <= 0 or _night_end.is_on():
		return
	_purse_kept_at = _waves.seconds
	Goals.keep()
	Daily.keep()
	Memory.keep_purse(0 if _is_test_night else _level_up.build.gold)


## Tells it when that reaches a goal. In a test crowd nothing counts.
func _count_goal(what: StringName, amount: int = 1) -> void:
	if _waves == null or _is_in_camp:
		return
	var news: Array[Goals.Goal] = []
	if DailyRun.now == null or not Goals.is_ahead(what):
		news = Goals.count(what, amount)
	_tell_goals(news + Daily.count(what, amount))


func _tell_goals(news: Array[Goals.Goal]) -> void:
	if not news.is_empty():
		_goal_banner.tell(news)
		_lock_weapons()


## An evolution or fusion goes into the recipe book. In a test crowd nothing counts.
func _find_recipe(made: WeaponKind) -> void:
	if _waves != null and Recipes.find(made.id):
		_new_recipe = made
	_count_goal(StringName("made_" + made.id))


func _tell_recipe() -> void:
	if _new_recipe != null:
		_goal_banner.tell_recipe(_new_recipe)
		_new_recipe = null


## What goes on all the time.
func _watch_goals() -> void:
	if _waves == null or _health.left <= 0:
		return
	if not _has_caught_up and _waves.seconds > CATCH_UP_AT:
		_has_caught_up = true
		_tell_goals(Goals.catch_up())
	_tell_goals(Daily.count(&"level", _level_up.build.level))  # Goals would add them up
	_count_goal(&"seconds", Night.whole_seconds(_waves.seconds))
	_earn(_wages.due(_waves.seconds))
	var is_there := _camp.visible and not _is_inside and _hero.place.distance_to(_camp.fire()) < BY_FIRE
	_by_fire = _by_fire + Horde.TICK if is_there else 0.0
	_count_goal(&"by_the_fire", int(_by_fire))


## Whether a show may begin.
func _is_free() -> bool:
	return _health.left > 0 and _sunrise == null and not _night_end.is_on() and not (_level_up.is_busy() or _chest_show.visible or _boss_show.visible or _treasure_show.visible)


func _look_for_boss() -> void:
	if _boss_due < 0 or not _is_free():
		return
	if _waves.is_last_boss(_boss_due) and not _is_dawn:
		_is_dawn = true
		_waves.is_quiet = true
		_visitors.send_away()
		_begin_sunrise(RED_SUN)
		return
	_level_up.stand_still()
	_boss_show.begin(EnemyKind.load_all()[_boss_due])


func _begin_sunrise(colour: Color, wait: float = 0.0) -> void:
	if _boss != null and _boss.is_away():  # it never comes down again
		_forget_boss()
	_sunrise = Sunrise.new(_hero.place.y, wait)
	_sunrise.burnt.connect(func(place: Vector2, kind: int) -> void:
		_bursts.add_dead(place, kind)
		if _boss != null and kind == _boss.kind:
			_forget_boss())
	_sun_view.use(_sunrise, colour)
	_sounds.play(&"burn")


func _shine() -> void:
	if _sunrise != null and _sunrise.tick(_horde):
		_sunrise = null
		_sun_view.use(null)
		_dawn_waits = _has_won


func _look_for_dawn() -> void:
	if _dawn_waits and _is_free():
		_dawn_waits = false
		_level_up.stand_still()
		_dawn_show.begin()


## Standing at the Anvil with two weapons that are ready, it asks whether to fuse them.
func _look_for_anvil() -> void:
	if _kept != _kept_for_anvil():
		_use_build()  # the hint about evolving changes
	var metres := _anvil.place.distance_to(_hero.place) if _anvil.is_there() else INF
	_anvil_hint.show_for(_level_up.build, _anvil.is_there(), metres < ANVIL_NEAR)
	if metres > ANVIL_NEAR:
		_declined.clear()
	if metres > ANVIL_REACH or not _anvil.has_landed():
		return
	if not _is_free():
		return
	var fusions := _level_up.build.ready_to_fuse().filter(func(one: WeaponKind) -> bool: return one.id not in _declined)
	if fusions.is_empty():
		return
	_level_up.stand_still()
	_fusion_offer.begin(fusions[0])


func _send_boss() -> void:
	var is_last := _kinds[_boss_due].id == BossRush.NIGHTMARE
	_horde.take_away_all(_boss_due)  # the stronger one takes its place
	_boss = _make_boss(_boss_due)
	_boss_due = -1
	_anger = 0.0
	if is_last and BossRush.now == null:
		_health.recover(BEFORE_LAST_FIGHT)
	if _is_inside:
		_boss.most_health = _waves.send_boss_to(_boss.kind, _horde, _dungeon.fight.boss_place(_hero.place))
	elif BossRush.now != null:
		_boss.most_health = _waves.send_boss_to(_boss.kind, _horde, _across_from(_hero.place))
	else:
		_boss.most_health = _waves.send_boss(_boss.kind, _horde, _hero.place)
	_boss_since = _waves.seconds
	_boss.warned.connect(func() -> void: _sounds.play(&"rumble", randf_range(0.95, 1.05)))
	_boss.burst.connect(func() -> void:
		_sounds.play(&"slam" if is_last or _is_inside or _boss is GiantToad else &"break" if _boss is GiantBat else &"roots", randf_range(0.9, 1.1))
		_sounds.buzz(60 if is_last else 0)
		_shake.start(3.0 if is_last else 2.0, 0.25))
	_root_view.use(_boss)
	_boss_bar.begin(EnemyKind.load_all()[_boss.kind].name)
	_stats_label.visible = Settings.tests and not is_last  # it would cover the giant face
	_boss_bar.reparent(%Bottom)  # at the top it would cover their faces
	_boss_bar.get_parent().move_child(_boss_bar, 0)
	_level_up.go_on()


func _make_boss(kind: int) -> Boss:
	if _is_inside:
		return _make_gravekeeper(kind)
	match _kinds[kind].id:
		BossRush.NIGHTMARE:
			return _make_nightmare(kind)
		&"gravekeeper":
			return _make_gravekeeper(kind)
		&"giant_bat":
			return _make_giant_bat(kind)
		&"giant_toad":
			return _make_giant_toad(kind)
	return Boss.new(kind)


func _make_giant_toad(kind: int) -> GiantToad:
	var toad := GiantToad.new(kind, _map, randi())
	toad.frog_kind = EnemyKind.find(_kinds, &"frog")
	toad.frog_health = roundi(_waves.health_of(toad.frog_kind))
	toad.leapt.connect(func() -> void: _sounds.play(&"croak", 0.5))
	toad.licked.connect(func() -> void: _sounds.play(&"whip", 0.75))
	toad.caught.connect(func() -> void: _sounds.play(&"gather", 0.6))
	toad.got_stuck.connect(func() -> void:
		_sounds.play(&"thud", 0.8)
		_shake.start(2.0, 0.2))
	toad.spat.connect(func() -> void: _sounds.play(&"spit", 0.8))
	return toad


func _make_giant_bat(kind: int) -> GiantBat:
	var bat := GiantBat.new(kind, _map, randi())
	bat.screamed.connect(func() -> void: _sounds.play(&"screech", randf_range(0.9, 1.05)))
	bat.swooped.connect(func() -> void: _sounds.play(&"whip", 0.6))
	bat.landed.connect(func() -> void:
		_sounds.play(&"thud", 0.8)
		_shake.start(2.5, 0.25))
	return bat


func _show_giant_bat() -> void:
	var bat := _boss as GiantBat
	var number := bat.find(_horde) if bat != null else -1
	if number < 0:
		_bat_view.show_bat(null, Vector2.ZERO)
		return
	_bat_view.show_bat(bat, Vector2(_horde.old_x[number], _horde.old_z[number]).lerp(
		Vector2(_horde.x[number], _horde.z[number]), clampf(_tick_time / Horde.TICK, 0.0, 1.0)))


func _make_gravekeeper(kind: int) -> Gravekeeper:
	var keeper := Gravekeeper.new(kind, _map)
	keeper.lit.connect(func() -> void: _sounds.play(&"fire", randf_range(0.75, 0.85)))
	keeper.let_go.connect(func() -> void: _sounds.play(&"spit", randf_range(1.1, 1.3)))
	keeper.sank.connect(func() -> void: _sounds.play(&"drill", 0.7))
	return keeper


func _show_gravekeeper(delta: float) -> void:
	var keeper := _boss as Gravekeeper
	_horde_view.boss_sunk = keeper.sunk if keeper != null else 0.0
	var souls: Array[Gravekeeper.Soul] = []
	if keeper != null:
		souls = keeper.souls
		var number := keeper.find(_horde)
		_lantern_view.circle(Vector2.INF if number < 0 else Vector2(_horde.old_x[number], _horde.old_z[number]).lerp(
			Vector2(_horde.x[number], _horde.z[number]), clampf(_tick_time / Horde.TICK, 0.0, 1.0)), delta)
	_soul_view.show_souls(souls, delta, _tick_time)
	_room_view.light_lantern(_lantern_view.place, _lantern_view.shine())


func _make_nightmare(kind: int) -> Nightmare:
	var kinds := EnemyKind.load_all()
	var small := EnemyKind.find(kinds, &"nightmare_small")
	var nightmare := Nightmare.new(kind, small, randi())
	nightmare.small_health = roundi(kinds[small].health * _waves.health_part())
	nightmare.spat.connect(func() -> void: _sounds.play(&"spit", randf_range(0.9, 1.1)))
	return nightmare


## It falls apart, pushes everyone away, and leaves a good chest, a magnet and the Anvil.
func _end_boss(place: Vector2) -> void:
	if _boss is Nightmare:
		_bursts.crumble(place, _boss.kind, Nightmare.FOG_BELOW)
	else:
		_boss_fall.begin(place, _boss.kind)
		if _boss is Gravekeeper:
			_lantern_view.fall()
	_horde.push_back(place, 8.0, 3.0)
	_health.keep_safe(1.5)
	_sounds.play(&"boss_falls")
	_sounds.buzz(200)
	if DailyRun.now == null and BossRush.now == null:
		_finds.drop(Finds.MAGNET, _map.nearest_walkable(place + Vector2(0.0, 1.6)))
	var is_last := _boss is Nightmare
	_shake.start(5.0 if is_last else 4.0, FALLS_APART if is_last else 0.6)
	if _is_inside:
		_forget_boss()
		_chests.drop(_map.nearest_walkable(place + Vector2(-1.4, 0.0)), _dungeon.chest_items(), true)
		if _dungeon.treasure != &"" and _level_up.build.level_of(_dungeon.treasure) == 0:
			_finds.drop(_dungeon.treasure, _map.nearest_walkable(place + Vector2(1.4, 0.0)))
		_dungeon.fight.boss_is_beaten()
		return
	if DailyRun.now != null or BossRush.now != null:
		_run_is_won = true  # after this tick
		_forget_boss()
		return
	_chests.drop(_map.nearest_walkable(place + Vector2(-1.4, 0.0)), LAST_CHEST if is_last else BOSS_CHEST)
	if is_last:
		_has_won = true
		_count_goal(&"dawn")
		_count_goal(StringName("dawn_" + _place))
		_health.keep_safe(FALLS_APART + Sunrise.SECONDS + 1.0)
		_begin_sunrise(GOLDEN_SUN, FALLS_APART)
	elif not _anvil.is_there():
		_anvil.put(_map.nearest_walkable(place + Vector2(1.4, 0.0)))
	_forget_boss()


func _forget_boss() -> void:
	_boss = null
	_horde.boss_weak = 1.0
	_stats_label.visible = Settings.tests
	_root_view.use(null)
	_boss_bar.hide()


## Arrows to what is out of sight.
func _point() -> void:
	if _is_in_camp or _is_visiting:
		_pointers.hide()
		return
	if _boss is Gravekeeper:
		_boss_bar.show_health(_boss.health_part(_horde))
	if _is_inside:  # only the way out
		_pointers.point_out(_hero.foot(), PackedVector2Array([] if _dungeon.room.is_closed else [_dungeon.room.door()]),
			_rewards_here(), _last_of_wave())
		return
	var wanted := PackedVector2Array()
	wanted.append_array(_rewards_here())
	if _anvil.is_there():
		wanted.append(_anvil.place)
		_anvil.make_way(_hero.place)
	var feared := PackedVector2Array()
	var boss := _boss.find(_horde) if _boss != null else -1
	if boss >= 0:
		feared.append(Vector2(_horde.x[boss], _horde.z[boss]))
		_boss_bar.show_health(_boss.health_part(_horde))
		_anger = lerpf(_anger, 1.0 - _boss.health_part(_horde), 0.06)
		_horde_view.colour_fog(_anger)
		_horde_view.boss_height = lerpf(_boss.old_height, _boss.height, clampf(_tick_time / Horde.TICK, 0.0, 1.0))
	_pointers.follow(_hero.foot(), wanted, feared)
	var friend := _visitors.pointed_at()
	_pointers.follow_friends(PackedVector2Array([friend] if friend != Vector2.INF and _knows_friend() else []), _visitors.is_in_a_hurry())
	_pointers.follow_dungeons(PackedVector2Array([_dungeon.door()] if _dungeon.is_felt(_hero.place) and _explored.sees(_dungeon.door()) else []))
	_pointers.follow_treasure(_nearest_of(_seen_treasures()))
	var is_hurt := _health.left < _health.most
	_pointers.follow_spots(_only_seen(_spots.felt(_hero.place, Spots.SHRINE)),
		_only_seen(_spots.felt(_hero.place, Spots.CAMPFIRE)) if is_hurt else PackedVector2Array())


func _only_seen(places: PackedVector2Array) -> PackedVector2Array:
	return PackedVector2Array(Array(places).filter(_explored.sees))


## Chests and unique things, but not those on the other side of a dungeon's door.
func _rewards_here() -> PackedVector2Array:
	var places := PackedVector2Array()
	for chest: Chests.Chest in _chests.lying:
		if chest.is_found:
			places.append(chest.place)
	for find: Finds.Find in _finds.lying:
		if find.kind == Finds.GRAVE_CANDLE or (_is_hidden_weapon(find) and _hidden.is_felt(_hero.place) and _explored.sees(find.place)):
			places.append(find.place)
	return PackedVector2Array(Array(places).filter(_is_out_here))


func _is_hidden_weapon(find: Finds.Find) -> bool:
	return _hidden != null and _hidden.weapon != null and find.kind == _hidden.weapon.id and find.place == _hidden.place


func _gather(worth: int) -> void:
	if worth > 0:
		_hints.has_gathered()
	if worth > 0 and _waves != null and _health.left > 0 and not _night_end.is_on():  # no cards in a test crowd: they would stop the measuring
		_level_up.gather(worth)


## A candle gives little: one coin or a few cloves. There are many of them.
func _break_candle(place: Vector2) -> void:
	_dungeon.has_broken(place)
	_bursts.add_dead(place, _candle)
	_sounds.play(&"break", randf_range(1.2, 1.45))
	var spot := _map.nearest_walkable(place + Vector2(0.0, 0.4))
	if _finds.gives_gold():
		_coins.drop(spot, Breakables.coin_worth(_waves.seconds), _hero.place)
	else:
		_cloves.drop(spot, Breakables.clove_worth(_waves.seconds) * 2, _hero.place)


func _break(place: Vector2, kind: int) -> void:
	if kind == _candle:
		_break_candle(place)
		return
	_breakables.has_broken(place)
	_bursts.add_dead(place, kind)
	_sounds.play(&"break", randf_range(0.9, 1.15))
	var find := _finds.roll()
	if find != &"":
		_finds.drop(find, _map.nearest_walkable(place))
	var seconds := _waves.seconds if _waves != null else 0.0
	if _finds.gives_gold():
		for spot: Vector2 in Breakables.places_round(place, Breakables.COINS):
			_coins.drop(spot, Breakables.coin_worth(seconds), _hero.place)
		return
	for spot: Vector2 in Breakables.places_round(place, Breakables.CLOVES):
		_cloves.drop(spot, Breakables.clove_worth(seconds), _hero.place)


func _use_visitors() -> void:
	_visitors = Visitors.new(randi())
	_visitor_view.use(_visitors)
	_visitors.came.connect(func(guest: Visitors.Guest) -> void:
		_visitor_view.puff(guest.place)
		_sounds.play(&"visitor")
		_sounds.buzz(25))
	_visitors.was_met.connect(func(guest: Visitors.Guest) -> void:
		Memory.remember(guest.look)
		_sounds.play(&"hello")
		_sounds.buzz(25)
		if guest.kind.does == &"shop":
			_open_shop(guest)
		elif guest.kind.does == &"deal":
			_offer_deal(guest))
	_visitors.arrived.connect(func(guest: Visitors.Guest) -> void:
		_count_goal(&"saved")
		_sounds.play(&"power")
		_sounds.buzz(40)
		_visitor_view.puff(guest.place)
		guest.thanks = Shop.new(_level_up.build, randi(), 0.0, Shop.THANKS)
		_level_up.stand_still()
		_shop_screen.begin(guest.thanks, _level_up.build, guest.look, true))
	_visitors.went.connect(func(guest: Visitors.Guest) -> void:
		_visitor_view.puff(guest.place)
		if guest.goal != Vector2.INF:
			_visitor_view.puff(guest.goal)
		_sounds.play(&"poof"))


func _look_for_visitors() -> void:
	_look_for_second_weapon()
	if _waves == null or _health.left <= 0 or _is_inside:
		return
	var is_calm := _boss == null and _boss_due < 0 and not _waves.is_quiet and not _is_dawn
	_visitors.tick(_waves.seconds, _hero.place, _map, is_calm and _is_free(), _is_free())


func _use_spots() -> void:
	_spots = Spots.new(randi())
	_spot_view.use(_spots)
	_spots.counted.connect(func(spot: Spots.Spot) -> void:
		_sounds.play(&"item", 0.8 + 0.7 * spot.charge)
		_sounds.buzz(12))
	_spots.powered.connect(func(spot: Spots.Spot) -> void:
		_level_up.build.lend(_spots.power.boosts, _spots.power.part)
		_use_build()
		_visitor_view.puff(spot.place)
		_hero.flash()
		_sounds.play(&"power")
		_sounds.buzz(60))
	_spots.power_ended.connect(func() -> void:
		_level_up.build.lend()
		_use_build()
		_sounds.play(&"poof"))
	_spots.healed.connect(func(_spot: Spots.Spot, health: int) -> void:
		var before := _health.left
		_health.heal(health)
		_numbers.add_healing(_hero.place, _health.left - before)
		_health_bar.light_up()
		_sounds.play(&"heal", 1.25))


func _use_carts() -> void:
	_cart_damage = 0
	_carts = Carts.new(_map, randi()) if _map.is_underground() else null
	if _carts == null:
		return
	_carts.rattled.connect(func(_line: Rails.Line) -> void:
		_sounds.play(&"rails", randf_range(0.95, 1.05))
		_sounds.buzz(30))
	_carts.ran_over.connect(func(enemies: int) -> void: _count_goal(&"run_over", enemies))
	_carts.rolled.connect(func(line: Rails.Line) -> void:
		_sounds.play(&"cart", randf_range(0.95, 1.05))
		if line.distance_to(_hero.place) < 6.0:
			_shake.start(1.2, 0.5))


func _use_dungeon() -> void:
	_dungeon = Dungeon.new(_map, randi())
	_dungeon_view.use(null)
	_dungeon.came.connect(func() -> void:
		_land.renew(Dungeon.yard_of(_dungeon.area))
		_horde.make_way(Rect2(_dungeon.area))
		_dungeon_view.use(_dungeon)
		_room_view.use(_dungeon)
		_use_fight(_dungeon.fight)
		_horde.take_away_all(_candle))  # of one that was here before
	_dungeon.gate_moved.connect(func(opens: bool) -> void:
		_sounds.play(&"rattle", 0.6 if opens else 0.5)
		_sounds.buzz(20))


func _look_for_spots() -> void:
	if _waves == null or _health.left <= 0:
		return
	_dungeon.light_candles(_horde, _candle, _candle_health, _hero.place, _is_inside)
	_spots.tick(_place_outside(), _health.left < _health.most and not _is_inside)


## Standing on the X digs it up.
func _look_for_treasure() -> void:
	if _treasure == null or _waves == null or _health.left <= 0 or _is_inside or _set_out_left > 0.0:
		return
	if _is_dawn or not _treasure.tick(_hero.place, _is_free()):
		return
	if _hints.has_opened(Hints.TREASURE):
		Memory.remember_hint(Hints.TREASURE)
	_count_goal(&"dug")
	_sounds.play(&"chest")
	_sounds.buzz(50)
	_hint_view.modulate.a = 0.0  # it would stand still behind the cards
	_level_up.offer_gifts(_treasure.count - 1)


func _use_wisps() -> void:
	_wisp_view.forget()
	_wisps = Wisps.new(_map, randi()) if _place == Places.MARSH else null
	if _wisps == null:
		return
	_wisps.came.connect(func(is_trap: bool) -> void: _sounds.play(&"lure" if is_trap else &"wisp"))
	_wisps.set_off.connect(func(is_trap: bool) -> void:
		_sounds.play(&"lure" if is_trap else &"wisp", 1.25)
		_sounds.buzz(15))
	_wisps.ended.connect(_end_wisp)


## A chest, or enemies all round. The bait of a trap is real gold, so being wrong isn't only bad.
func _end_wisp(place: Vector2, is_trap: bool) -> void:
	var spot := _map.nearest_walkable(place)
	if is_trap:
		_sounds.play(&"lure", 0.6)
		_waves.begin_moment(&"ring", TRAP + int(_waves.seconds / 60.0) * TRAP_MORE, _horde, _hero.place)
	else:
		_sounds.play(&"power")
		_sounds.buzz(40)
		_visitor_view.puff(spot)
		_chests.drop(spot, 1)
		_count_goal(&"wisp")
	for number: int in BAIT:
		_coins.drop(_map.nearest_walkable(spot + Vector2.from_angle(TAU * number / BAIT) * 0.9), Breakables.coin_worth(_waves.seconds), _hero.place)


func _look_for_wisps() -> void:
	if _wisps == null or _waves == null or _health.left <= 0 or _is_inside or _set_out_left > 0.0:
		return
	var is_calm := _boss == null and _boss_due < 0 and not _waves.is_quiet and not _is_dawn
	_wisps.tick(_hero.place, is_calm, _is_free())


## Everything of this world finds its place, a bit every frame.
func _lay_out() -> void:
	var left_out: Array[StringName] = []
	if _map.is_underground():
		left_out.append(Layout.DUNGEON)  # no room for a building down there
	if _hidden.weapon == null:
		left_out.append(Layout.WEAPON)
	_layout = Layout.new(_map, randi(), left_out)
	_layout.dungeon = _dungeon
	_layout.settled.connect(_put)
	if BossRush.now != null or _place == Places.VILLAGE:
		_layout.leave_empty()


func _put(kind: StringName, place: Vector2) -> void:
	match kind:
		Layout.TREASURE:
			_treasure.add(place)
		Layout.CHEST:
			_chests.lay(place)
		Layout.WEAPON:
			_hidden.place = place
			_finds.drop(_hidden.weapon.id, place)
		Spots.SHRINE, Spots.CAMPFIRE:
			_spots.put(kind, place)


func _use_treasure() -> void:
	_treasure = TreasureMap.new()
	_treasure_view.use(_treasure)
	_treasure.scooped.connect(func(_at: Vector2) -> void:
		_sounds.play(&"land", randf_range(0.6, 0.75))
		_sounds.buzz(15))


## Where the hero is, or the door they went in through.
func _place_outside() -> Vector2:
	return _dungeon.door() if _is_inside else _hero.place


## Walking through the gate, or back out. Not during a boss fight or at dawn: then the gate stays down.
func _look_for_doors() -> void:
	if _waves == null or not _is_free():
		return
	if _is_inside:
		_dungeon.fight.tick(_horde, _hero.place, _waves)
		if _dungeon.room.is_leaving(_hero.place):
			_crossing = CROSS_SECONDS
		return
	var is_calm := _boss == null and _boss_due < 0 and not _waves.is_quiet and not _is_dawn
	_dungeon.move_gate(_hero.place, is_calm)
	if is_calm and _dungeon.is_entering(_hero.place):
		_crossing = CROSS_SECONDS
		_sounds.play(&"land", 0.7)


## When a wave is almost beaten: where the others are.
func _last_of_wave() -> PackedVector2Array:
	var places := PackedVector2Array()
	if not _dungeon.fight.coming.is_empty() or _horde.count - _horde.standing > LAST_FEW:
		return places
	for i: int in _horde.count:
		if not _horde.stands(i):
			places.append(Vector2(_horde.x[i], _horde.z[i]))
	return places


func _use_fight(fight: DungeonFight) -> void:
	fight.door_moved.connect(func(closes: bool) -> void:
		_sounds.play(&"slam" if closes else &"rattle", 1.2 if closes else 0.6)
		_sounds.buzz(50 if closes else 25)
		if closes:
			_shake.start(2.0, 0.2))
	fight.wave_began.connect(func(number: int) -> void:
		_wave_text.say("Wave %d of %d" % [number, fight.wave_count()])
		_sounds.play(&"rumble", 1.0 + 0.1 * number))
	fight.boss_due.connect(func() -> void:
		_boss_due = EnemyKind.find(EnemyKind.load_all(), fight.boss))
	fight.was_won.connect(func() -> void:
		_wave_text.say("Beaten!", Pointers.GOLD)
		_sounds.play(&"power")
		_sounds.buzz(60))


## In the dark between the forest and the room.
func _cross_over() -> void:
	_is_inside = not _is_inside
	_room_view.visible = _is_inside
	_land.visible = not _is_inside
	_flock_warning.clear()
	_arsenal.use([])  # nothing that was thrown comes along
	_hunt.souls.clear()
	if _grove != null:
		_grove.roots.clear()
	_root_view.others = []
	_use_build()
	_small_map.visible = not _is_inside
	if _is_inside:
		_horde.park()
		_map.indoors = _dungeon.room
		_hero.place = _dungeon.room.inside()
		_light = RoomView.LIGHT
	else:
		_map.indoors = null
		_horde.unpark()
		_hero.place = _dungeon.door() + Vector2(0.0, 0.4)
		_light = _wanted_light()
		_horde.push_back(_hero.place, HIT_PUSH_REACH, HIT_PUSH)
		_health.keep_safe(OUTSIDE_SAFE)
	NightLight.apply(_light)
	_dungeon.light_candles(_horde, _candle, _candle_health, _hero.place, _is_inside)
	_follow_hero()
	_move_horde(0.0)


func _stay_outside() -> void:
	_wave_text.stop()
	_is_inside = false
	_crossing = 0.0
	_curtain.color.a = 0.0
	_room_view.hide()
	_land.show()
	_small_map.show()


## The nearest fire lights up the ground round it.
func _shine_fire() -> void:
	var nearest := INF
	var light := Vector4.ZERO
	if _camp.visible and _camp.is_lit:
		nearest = _camp.fire().distance_to(_hero.place)
		light = Vector4(_camp.fire().x, _camp.fire().y, FIRE_REACH, _spot_view.fire_strength(Spots.BURNS))
	for spot: Spots.Spot in _spots.near:
		var away := spot.place.distance_to(_hero.place)
		if spot.kind == Spots.CAMPFIRE and not spot.is_used and away < nearest:
			nearest = away
			light = Vector4(spot.place.x, spot.place.y, FIRE_REACH, _spot_view.fire_strength(spot.left))
	if _dungeon.is_there() and _dungeon.door().distance_to(_hero.place) < nearest:
		nearest = _dungeon.door().distance_to(_hero.place)
		light = Vector4(_dungeon.door().x, _dungeon.door().y, FIRE_REACH,
			_spot_view.fire_strength(Spots.BURNS) * _dungeon.light_at_door())
	for find: Finds.Find in _finds.lying:
		if _is_hidden_weapon(find) and find.place.distance_to(_hero.place) < nearest:
			nearest = find.place.distance_to(_hero.place)
			light = Vector4(find.place.x, find.place.y, Hidden.LIGHT, _spot_view.fire_strength(Spots.BURNS))
	var guest := _visitors.guest
	if guest != null and guest.goal.distance_to(_hero.place) < nearest:
		light = Vector4(guest.goal.x, guest.goal.y, FIRE_REACH, _spot_view.fire_strength(Spots.BURNS))
	if _village_view.visible:
		light = _village_view.light()
	RenderingServer.global_shader_parameter_set("fire_light", light)


func _open_shop(guest: Visitors.Guest) -> void:
	if guest.shop == null:
		guest.shop = Shop.new(_level_up.build, randi(), _waves.seconds)
		if guest.is_friend:
			guest.shop.lower_prices(Visitors.FRIEND_PRICE)
	_level_up.stand_still()
	_shop_screen.begin(guest.shop, _level_up.build, guest.look)


## What was bought. Finds hop out beside the hero and lie ready until they are picked up.
func _hand_over(good: Shop.Good) -> void:
	var beside := _hero.place + Vector2.from_angle(TAU * (_things_bought % 5) / 5.0 + 0.6) * 2.0
	_things_bought += 1
	if _visitors.guest != null and _visitors.guest.kind.does == &"shop":  # the Worker gives, and sells nothing
		_count_goal(&"bought")
	match good.does:
		&"drop":
			_finds.drop(good.what, _map.nearest_walkable(beside))
		&"chest":
			_chests.drop(_map.nearest_walkable(beside), good.amount)
		&"level":
			_level_up.build.choose(good.what)
			_use_build()
			_sounds.play(&"power")
		&"most_health":
			_health.change_most(good.amount)
		&"gold":
			_earn(good.amount)
		&"soup":
			_health.change_most(good.amount)
			_health.heal(_health.most)
			_hero.show_healing()
			_sparkles.begin()
			_health_bar.light_up()
			_sounds.play(&"heal")
		_:
			push_error("The shop sells '%s', but nobody knows what that does" % good.does)


func _offer_deal(guest: Visitors.Guest) -> void:
	if guest.deal == null:
		guest.deal = Deal.pick(_level_up.build, randi())
	if guest.deal == null:  # every deal is made
		_visitors.say_goodbye()
		return
	_level_up.stand_still()
	_deal_offer.begin(guest.deal, guest.look)


func _make_deal(deal: Deal) -> void:
	_level_up.build.make_deal(deal)
	_health.change_most(roundi(_health.most * deal.health))
	_use_build()
	_deals_made.add_child(ShopScreen.make_picture(deal.icon, Vector2.ONE * DEAL_ICON))
	_sounds.play(&"power")
	_visitors.say_goodbye()
	_level_up.go_on()


func _leave_shop() -> void:
	if _visitors.guest != null and _visitors.guest.shop != null and _visitors.guest.shop.is_sold_out():
		_visitors.say_goodbye()
	_level_up.go_on()


func _bite(number: int) -> void:
	_sounds.play(&"bite", 0.9 + 0.12 * number)
	_sounds.buzz(15)
	if number < EatShow.BITES:
		return
	_hero.show_healing()
	_sparkles.begin()
	_health_bar.light_up()
	_numbers.add_healing(_hero.place, _eaten)
	_sounds.play(&"heal")
	_sounds.buzz(35)


func _earn(gold: int) -> void:
	if gold > 0 and _health.left > 0:
		_level_up.build.earn(gold)
		_sounds.play(&"coin", randf_range(0.97, 1.06))


func _look_for_finds() -> void:
	if _health.left <= 0 or not _is_free():  # one of them has a show
		return
	var found := _finds.tick(_hero.place, _health.left < _health.most)
	match found:
		&"":
			return
		Finds.FOOD:
			var before := _health.left
			_health.heal(roundi(Finds.FOOD_HEALS * _level_up.build.boost(&"food")))
			_eaten = _health.left - before
			_eat_show.begin(_finds.taken_from)
			_count_goal(&"eaten")
		Finds.MAGNET:
			_cloves.call_all()
			_coins.call_all()
			_sounds.play(&"magnet")
			_sounds.buzz(30)
		Finds.BOMB:
			_bomb = Bomb.new(_hero.place, _boss.most_health if _boss != null else 0)
			_sounds.play(&"bomb")
			_sounds.buzz(90)
			_shake.start(4.0, 0.4)
		Finds.GRAVE_CANDLE:
			_level_up.stand_still()
			_treasure_show.begin(_level_up.build.take_treasure(Finds.GRAVE_CANDLE))
		_:
			_take_weapon(found)


## A weapon that lay hidden: it fights along right away, and from now on it comes as a card. Not for a test night.
func _take_weapon(id: StringName) -> void:
	_level_up.stand_still()
	var card := _level_up.build.take_weapon(id)
	if not Goals.is_trial:
		Memory.keep_weapon(id)
	_count_goal(StringName("found_" + id))
	_use_build()
	_treasure_show.begin(card, "Found in %s" % Places.name_inside(_place), "From now on it can be one of your cards")


## Walking over a chest opens it. During a level-up it waits.
func _look_for_chest() -> void:
	if not _is_free():
		return
	var chest := _chests.tick(_hero.place)
	if chest == null:
		return
	if _hints.has_opened():
		Memory.remember_hint(Hints.CHEST)
	var build := _level_up.build
	var evolved := build.evolve(_kept_for_anvil())  # always first, on top of the rest
	var upgrades := build.improve(chest.items)
	var gold := _chests.gold_in(chest.items, upgrades.size())
	if evolved != null:
		upgrades.push_front(evolved)
		_chest_show.evolving.connect(func() -> void: _evolution_show.begin(build.weapon(evolved.id)), CONNECT_ONE_SHOT)
	gold = build.earn(gold)
	_count_goal(&"opened")
	if evolved != null:
		_count_goal(&"evolved")
		_find_recipe(build.weapon(evolved.id))
	_level_up.stand_still()
	_chest_show.begin(chest.items, upgrades, gold, chest.is_golden)


## An evolved weapon can't fuse. So while the Anvil waits for two weapons, a chest doesn't evolve them.
func _kept_for_anvil() -> Array[StringName]:
	var kept: Array[StringName] = []
	if _anvil.is_there() and not _may_evolve_all:
		for fusion: WeaponKind in _level_up.build.ready_to_fuse():
			kept.append_array(fusion.fuses)
	return kept


func _use_build() -> void:
	_arsenal.use(_level_up.build.weapons())
	_carried_bar.show_build(_level_up.build)
	_count_goal(&"weapons", _level_up.build.weapons().size())
	_hero.speed = Hero.SPEED * _level_up.build.boost(&"walking")
	_health.mending = _level_up.build.extra(&"mending")
	_kept = _kept_for_anvil()
	var evolving := _level_up.build.ready_to_evolve()
	if _evolve_hint.show_ready(evolving.filter(func(id: StringName) -> bool: return id not in _kept)):
		_sounds.play(&"item", 1.5)


## Measured from frame to frame by the clock: Godot's own delta is smoothed and would hide hiccups.
func _count_frame() -> void:
	var now := Time.get_ticks_usec()
	var frame_seconds := (now - _last_frame_usec) / 1000000.0
	var is_first := _last_frame_usec == 0
	_last_frame_usec = now
	if is_first:
		return
	_add_part(&"draw", RenderingServer.get_frame_setup_time_cpu() + _screen.draw_ms())
	_stats.add_frame(frame_seconds)
	if _measure.is_running():
		_measure.stats.add_frame(frame_seconds)
		_measure.frame(frame_seconds)
	if _stats.seconds >= STATS_SECONDS:
		_stats_label.text = "%.0f fps · %d enemies\nslowest %.0f ms · %d killed\n%s" % [
			_stats.fps(), _horde.count - _horde.standing, _stats.slowest_ms, _killed, _stats.parts_text()]
		if _measure.is_running():
			_stats_label.text += "\n" + _measure.progress()
		_stats.clear()


func _add_part(part: StringName, milliseconds: float) -> void:
	_stats.add_part(part, milliseconds)
	if _measure.is_running():
		_measure.stats.add_part(part, milliseconds)


func _set_up_tests() -> void:
	%TestsButton.pressed.connect(func() -> void:
		if not _may_pause():
			return
		_measure.stop()
		get_tree().paused = true
		_steering.release()
		_test_screen.begin())
	_test_screen.closed.connect(func() -> void:
		get_tree().paused = false
		_last_frame_usec = 0)
	add_child(_measure)
	_measure.size_wanted.connect(_set_horde_size)
	_measure.finished.connect(func(report: String) -> void:
		_report.text = report
		_copy_button.text = "Copy"
		_report_panel.show())
	_copy_button.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(_report.text)
		_copy_button.text = "Copied")
	_close_button.pressed.connect(_report_panel.hide)


func _begin_night() -> void:
	_measure.stop()
	if DailyRun.now != null:
		seed(DailyRun.now.luck())  # today everyone has the same world
	_start_over()
	_send_waves()
	randomize()


## Play, on the card of today's run.
func _go_on_run() -> void:
	if not _may_go_on_run():
		return
	_sounds.play(&"choose")
	_sounds.buzz(20)
	_is_rush_next = false
	_run_intro.begin(DailyRun.today())


func _may_go_on_run() -> bool:
	return _is_in_camp and _hop_left <= 0.0 and _journey == null and _sky == null and not _run_intro.visible


## Behind the dark: another place, somebody else, and the night begins at once.
func _begin_run() -> void:
	var plan := DailyRun.today()
	_daily_screen.close()
	_home = _place
	DailyRun.start(plan)
	_use_sizes()
	_travel(plan.place)
	_begin_aside()


## From the fire straight into something else than a night.
func _begin_aside() -> void:
	_menu.close()
	_menu.hide()
	_land.extra_above = 0.0
	_steering.release()
	_begin_night()
	_light = _wanted_light()
	_freeze_left = RunIntro.STAYS + RunIntro.OPENS * 0.5


## Back to the place and the hero that you had.
func _leave_run() -> void:
	if DailyRun.now == null and BossRush.now == null:
		return
	DailyRun.stop()
	BossRush.stop()
	_use_sizes()
	_travel(_home)


## Fight, on the card of the boss rush.
func _go_on_rush() -> void:
	if not _may_go_on_run() or not BossRush.is_open():
		return
	_sounds.play(&"choose")
	_sounds.buzz(20)
	_is_rush_next = true
	var count := BossRush.known().size()
	_run_intro.tell("The Arena", "enemies/nightmare", "Boss rush", "%d bosses in a row, and time is your score" % count if count > 1 else "Time is your score")


func _begin_rush() -> void:
	_daily_screen.close()
	_home = _place
	BossRush.start()
	_place = BossRush.ARENA  # no place on the way: you only get there from the card
	_map.travel(PLACE % _place)
	_begin_aside()


## First some levels, then the boss, with a moment before each.
func _look_for_rush() -> void:
	if BossRush.now == null or _waves == null or _boss != null or _boss_due >= 0 or _run_is_won or not _is_free():
		return
	_rush_wait -= Horde.TICK
	if _rush_wait > 0.0:
		return
	if not _has_levels:
		_has_levels = true
		_rush_wait = RUSH_BEFORE_BOSS
		_level_up.give(BossRush.levels())
		return
	BossRush.now.prepare(_waves)
	_waves.call_boss(BossRush.now.beaten)


## The other side of the arena, but never far out of sight.
func _across_from(hero: Vector2) -> Vector2:
	var place := _map.edge.pull_in(hero + Vector2(0.0, -Waves.BOSS_AWAY), 1.0)
	if place.distance_to(hero) < Waves.BOSS_AWAY * 0.7:  # they stand at the top
		place = _map.edge.pull_in(hero + (_map.edge.middle - hero).normalized() * Waves.BOSS_AWAY, 1.0)
	return _map.nearest_walkable(place)


## A boss of the rush fell: the next one, or the end.
func _end_rush_boss() -> void:
	_run_is_won = false
	var rush := BossRush.now
	rush.beaten += 1
	_sweep_away()
	_earn(BossRush.gold())
	_sounds.play(&"coin")
	if rush.is_over():
		_rush_result = rush.finish(_waves.seconds, not _is_test_night)
		_steering.release()
		_sounds.play(&"evolve")
		_end_night(NightEnd.RUSH_WON, RUN_WON_SECONDS)
		return
	_wave_text.say("%d of %d" % [rush.beaten, rush.bosses.size()], LevelCard.GOLD)
	_health.recover(BossRush.heals())
	_hero.show_healing()
	_sparkles.begin()
	_health_bar.light_up()
	_has_levels = false
	_rush_wait = RUSH_AFTER_BOSS


## Everybody but things bursts at once.
func _sweep_away() -> void:
	for i: int in _horde.count:
		if not _horde.stands(i):
			_bursts.add_dead(Vector2(_horde.x[i], _horde.z[i]), _horde.kind[i], _horde_kinds[_horde.kind[i]].size)
	for kind: int in _horde_kinds.size():
		if not _horde_kinds[kind].stands():
			_horde.take_away_all(kind)


## From the settings, after they said that they are sure: as if the game was just installed.
func _delete_save() -> void:
	Memory.wipe()
	Account.start_over()
	Characters.tried = &""
	_is_fast = false
	_travel(Places.FIRST)
	_land.extra_above = NightSky.FURTHER
	_go_to_camp(true)
	if _sky == null:
		_begin_sky()
	_sounds.play(&"poof")


func _use_sizes() -> void:
	EnemyKind.grow(_horde_kinds, DailyRun.has_rule(DailyRun.GIANTS))
	_horde.measure_kinds()
	_horde_view.use_sizes(_horde_kinds)


## The boss of the daily run fell: everyone goes with it.
func _win_run() -> void:
	_run_is_won = false
	_run_result = DailyRun.finish(_killed, _waves.seconds - _boss_since, not _is_test_night)
	_sweep_away()
	_waves.is_quiet = true
	_steering.release()
	_sounds.play(&"evolve")
	_wave_text.say("Finished!", LevelCard.GOLD)
	_end_night(NightEnd.RUN_WON, RUN_WON_SECONDS)


func _send_waves() -> void:
	if DailyRun.now != null:
		_waves = Waves.new(DailyRun.waves_of(_place), _horde_kinds, randi())
		_waves.crowd_part = DailyRun.now.rule.crowd
	elif BossRush.now != null:
		_waves = Waves.new(BossRush.now.waves_data(), EnemyKind.load_all(), randi())
		_waves.is_quiet = true
		BossRush.now.beaten = 0
	else:
		_waves = Waves.from_file(WAVES % _place, EnemyKind.load_all(), randi())
	_waves.is_first_night = Memory.is_new
	_wages = Wages.new()
	_waves.is_hard = Memory.is_hard() and DailyRun.now == null and BossRush.now == null
	_level_up.build.gold_part = Places.find(_place).gold_part * (HARD_GOLD if _waves.is_hard else 1.0)
	_clock.add_theme_color_override("font_color", Menu.RED if _waves.is_hard else Color.WHITE)
	if Characters.tried != &"" and DailyRun.now == null:
		_is_test_night = true
	_make_grove()
	_waves.boss_due.connect(func(kind: int) -> void: _boss_due = kind)
	_waves.flocks.coming.connect(func(way: Vector2, kind: StringName) -> void:
		_flock_warning.warn(way)
		_sounds.play(&"buzz" if kind == &"mosquitoes" else &"squeak", randf_range(0.95, 1.05)))
	_waves.ring_came.connect(func() -> void:
		_sounds.play(&"rumble", 0.8)
		_sounds.buzz(60)
		_shake.start(1.5, 0.5))
	_waves.wall_comes.connect(func(way: Vector2) -> void:
		_flock_warning.warn(way)
		_sounds.play(&"rumble", 1.2))
	_waves.diggers.dug.connect(func(place: Vector2) -> void:
		var is_wet := _map.is_shallow(floori(place.x), floori(place.y))
		if (is_wet or place.y < _hero.place.y) and _since_dug > 0.4:  # one sound for a whole group
			_since_dug = 0.0
			_sounds.play(&"bubbles" if is_wet else &"rumble", randf_range(0.9, 1.1) if is_wet else 1.5))


func _start_over(in_parts: bool = false) -> void:
	_stay_outside()
	_night_end.stop()
	_flock_warning.clear()
	_chest_show.stop()
	_evolution_show.stop()
	_treasure_show.stop()
	_hunt = SoulHunt.new(randi())
	_boss_show.stop()
	_boss_fall.stop()
	_lantern_view.stop()
	_boss_due = -1
	_sunrise = null
	_sun_view.use(null)
	_is_dawn = false
	_has_won = false
	_dawn_waits = false
	_dawn_show.stop()
	_dawn_choice.stop()
	_forget_boss()
	_anvil.clear()
	_declined.clear()
	_may_evolve_all = false
	_fusion_offer.stop()
	_shop_screen.stop()
	_deal_offer.stop()
	for old: Node in _deals_made.get_children():
		old.queue_free()
	_fusion_show.stop()
	_chests = Chests.new(randi())
	_chest_view.use(_chests)
	_use_visitors()
	_finds = Finds.new(randi())
	_find_view.use(_finds)
	_hidden = null
	_level_healed = 1
	_map.begin(randi())  # every night another world
	_mist.start_over(randi(), _map.edge)
	_use_spots()
	_use_dungeon()
	_use_carts()
	_use_wisps()
	_hidden = Hidden.new(_place)
	if DailyRun.now != null:
		_hidden.weapon = null  # what is hidden there waits for a night of your own
	_use_treasure()
	_lay_out()
	_use_map()
	_breakables = Breakables.new(_map, EnemyKind.load_all())
	_hero.start_over()
	_camp.build_up(_hero.place)
	_plant_view.start = _hero.place
	_board_view.start = _hero.place
	_book_view.start = _hero.place
	_crowd_view.start = _hero.place
	_village_view.use(_map)
	_villagers.use(_map)
	_ball = Ball.new(_map, _map.ball_at) if _map.ball_at != Vector2.INF else null
	if _ball != null:
		_ball.scored.connect(_cheer)
	_ball_view.show_ball(_ball)
	_stop_visit()
	_by_fire = 0.0
	_goal_banner.stop()
	Goals.begin_night()
	Daily.refresh()
	_has_caught_up = false
	Recipes.begin_night()
	_new_recipe = null
	_is_in_camp = false
	_set_out_left = 0.0
	_camera_shift = Vector3.ZERO
	_shake.stop()
	_hurt_edge.stop()
	_freeze_left = 0.0
	_pointers.show()
	$Margin.show()
	$Margin.modulate.a = 1.0
	if in_parts:
		_land.forget()
	else:
		_land.start_over(_hero.place)
	_arsenal.show()
	_last_frame_usec = 0
	_killed = 0
	_tally = Tally.new()
	_is_test_night = false
	_test_tools.never_hurt = false
	_run_result = null
	_rush_result = null
	_rush_wait = RUSH_AFTER_BOSS
	_has_levels = false
	_small_map.visible = BossRush.now == null  # nothing to find there
	_run_is_won = false
	_boss_since = -1.0
	_purse_kept_at = 0.0
	_hints = Hints.new(Memory.hints)
	_horde.clear()
	_cloves.clear()
	_coins.clear()
	_eat_show.stop()
	_sparkles.stop()
	_bomb = null
	_use_character()


## Who plays tonight, with their weapon and everything that lasts.
func _use_character() -> void:
	var one := Characters.current()
	_change_clothes()
	_level_up.start_over(Build.new(randi(), one.weapon, one.level, one.also))
	_lock_weapons()
	_use_plant()


## Everywhere you see them, they wear what you chose.
func _change_clothes() -> void:
	var one := Characters.current()
	_hero.become(one.id)
	_bursts.change_look(_hero_looks[one.id], Dress.picture(one))
	_crowd_view.change_clothes()
	_villagers.change_clothes()
	if _villagers.visible:
		_villagers.look_who_is_there()


## Some weapons only come as a card once you have found them, or after a goal.
func _lock_weapons() -> void:
	_level_up.build.locked.clear()
	if DailyRun.now != null:  # the same for everyone
		return
	for kind: WeaponKind in WeaponKind.load_all():
		if not kind.is_unlocked():
			_level_up.build.locked.append(kind.id)


## What the garlic plant gives, for the night that begins next.
func _use_plant() -> void:
	var rule := DailyRun.rule()
	var gifts := Plant.gifts() if rule == null else {}  # there everyone is as strong
	_level_heal = Health.LEVEL_HEAL + int(gifts.get(&"level_heal", 0.0))
	var boosts := Characters.current().boosts
	for what: StringName in boosts:
		gifts[what] = gifts.get(what, 0.0) + boosts[what]
	_health = Health.new(Health.START + int(gifts.get(&"health", 0.0)))
	if rule != null:
		_health = Health.new(DailyRun.health_with(rule, _health.most))
		if rule.cloves > 0.0:
			gifts[&"cloves"] = gifts.get(&"cloves", 0.0) + rule.cloves
		_level_up.build.weapon_slots = rule.weapons
	_health.mending = gifts.get(&"mending", 0.0)
	_level_up.build.lasting = gifts
	_level_up.build.rerolls = Build.REROLLS + int(gifts.get(&"reroll", 0.0))
	_level_up.build.skips = Build.SKIPS + int(gifts.get(&"skip", 0.0))
	_level_up.build.banishes = Build.BANISHES + int(gifts.get(&"banish", 0.0))
	_level_up.build.card_count = Build.CARDS + int(gifts.get(&"cards", 0.0))
	_lives_left = int(gifts.get(&"revive", 0.0))
	_picks_weapon = gifts.has(&"second_weapon")
	_chests.luck = 1.0 + (1.0 if gifts.has(&"chests") else 0.0) + gifts.get(&"chest_luck", 0.0)
	_visitors.expects_friend = gifts.has(&"merchant")
	_use_build()


## Starts the horde again from out of sight, so every size begins the same way.
func _set_horde_size(wanted: int) -> void:
	_waves = null
	_start_over()
	_horde.set_count(wanted, _hero.place)


func _follow_hero() -> void:
	var flight := _journey.flight() if _journey != null else Vector3.ZERO
	if not _is_making_place:
		_land.follow(_place_outside() + Vector2(0.0, minf(0.0, flight.z)))
	RenderingServer.global_shader_parameter_set("hero_position", _hero.foot())
	if _is_inside:
		var middle := _dungeon.room.looked_at(_hero.place)
		_camera.follow(Vector3(middle.x, 0.0, middle.y))
		return
	_camera.follow(_hero.foot() + _camera_shift + flight)
