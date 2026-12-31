class_name Emotes
extends RefCounted
## What you can show in the village: a bubble over your head for a moment. The server knows them by their number.

const WAVE := 0
const DANCE := 7
const BUBBLES: Array[StringName] = [&"balloon_wave", &"balloon_met", &"balloon_laugh", &"balloon_cry", &"balloon_angry",
	&"balloon_sleep", &"balloon_deal", &"balloon_dance"]
const SECONDS := 2.6
const DANCE_SECONDS := 3.2
const HOPS_PER_SECOND := 2.4
const HOP_HEIGHT := 0.32  # metres


static func seconds_of(emote: int) -> float:
	return DANCE_SECONDS if emote == DANCE else SECONDS


## How high a dancer is after so many seconds.
static func hop(age: float) -> float:
	return absf(sin(age * HOPS_PER_SECOND * PI)) * HOP_HEIGHT


## They turn round with every hop.
static func looks_left(age: float) -> bool:
	return int(age * HOPS_PER_SECOND) % 2 == 0
