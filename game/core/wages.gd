class_name Wages
extends RefCounted
## Gold for holding out: a little for every full minute, so a bad night brings something home too.

const GOLD := 10  # a minute

var _paid: int = 0  # minutes


## The gold that is due now.
func due(seconds: float) -> int:
	var minutes := floori(seconds / 60.0 + 0.0001)
	var gold := GOLD * maxi(0, minutes - _paid)
	_paid = maxi(_paid, minutes)
	return gold
