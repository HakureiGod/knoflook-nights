class_name DawnChoice
extends Question
## After the night is won: go home, or stay for a morning without end.

signal went_home
signal stayed


func begin(gold: int) -> void:
	_clear()
	_add_line("What now?", 64, Color.WHITE)
	_add_button("Go home", 60, true, went_home.emit)
	_add_line("Safe, with %d gold" % gold, 32, LevelCard.GOLD)
	_add_button("Stay", 48, false, stayed.emit)
	_add_line("Harder and harder", 30, Color("c8d3e0"))
	_open()
