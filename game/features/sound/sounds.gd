class_name Sounds
extends Node
## Plays the game's sounds and the small vibrations. Also while the game stands still.

const FOLDER := "res://assets/audio/"
const NAMES: Array[StringName] = [&"clove", &"level_up", &"card", &"choose", &"power", &"land", &"hurt", &"fall",
	&"swing", &"pan", &"cut", &"stab", &"smash", &"shield", &"ready", &"freeze", &"blizzard", &"whirl", &"sting", &"boom", &"crack", &"whip", &"block", &"squeak", &"thud", &"rattle", &"chest", &"item", &"gather", &"evolve", &"drill", &"fire", &"leviathan",
	&"rumble", &"boss", &"roots", &"boss_falls", &"hammer", &"sizzle", &"rails", &"cart", &"screech", &"flash",
	&"break", &"magnet", &"bite", &"heal", &"coin", &"bomb",
	&"visitor", &"hello", &"poof",
	&"spit", &"slam", &"burn", &"dawn",
	&"fireball", &"phoenix", &"glass",
	&"clank", &"brighter", &"suck", &"burst", &"tick", &"prize", &"jackpot",
	&"croak", &"bubbles", &"spores", &"buzz", &"wisp", &"lure"]
const VOICES := 12  # sounds at the same time
const CLOVE_WAIT := 45  # milliseconds; many cloves at once are one sound
## Cloves climb this ladder of half steps while the level bar fills. These five notes always sound good
## together.
const LADDER: Array[int] = [0, 2, 4, 7, 9, 12, 14, 16, 19]

var is_on: bool = true

var _sounds: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _last_clove: int = 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sound: StringName in NAMES:
		_sounds[sound] = load(FOLDER + sound + ".wav")
	for number: int in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = Settings.SOUND_BUS
		add_child(voice)
		_voices.append(voice)


func play(sound: StringName, pitch: float = 1.0) -> void:
	if not is_on:
		return
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = _sounds[sound]
	voice.pitch_scale = pitch
	voice.play()


## full: how full the level bar is, 0 to 1. You can hear the next level coming.
func play_clove(full: float) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_clove < CLOVE_WAIT:
		return
	_last_clove = now
	play(&"clove", clove_pitch(full))


static func clove_pitch(full: float) -> float:
	var step := clampi(int(full * LADDER.size()), 0, LADDER.size() - 1)
	return pow(2.0, LADDER[step] / 12.0)


func buzz(milliseconds: int) -> void:
	if is_on and Settings.vibration:
		Input.vibrate_handheld(milliseconds)
