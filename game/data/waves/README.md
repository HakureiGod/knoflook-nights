# Waves

One JSON file per place: which enemies come in which minute. Change a number, and the next build has it.

- `ceiling`: the most enemies on the field at once. More than that wait, and make the next ones tougher.
- `waves`: each one lasts until the next one's `minute`.
  - `crowd`: at least this many should be around the hero. Below it, new ones come three times as fast.
  - `per_second`: how many new ones come, also when the crowd is complete.
  - `health`: times the enemy's own health from `enemies.json`.
  - `speed`: times the enemy's own speed.
  - `damage`: times what a hit takes from the hero. Left out: 1.
  - `enemies`: the mix. `"slime_blue": 3, "slime_green": 1` is three blue ones for every green one.
- `flocks`: the bats. Each line lasts until the next one's `minute`.
  - `every`: seconds between two flocks, more or less.
  - `bats`: how many fly over in one flock. A flock that stays to circle and dive is half as large.
  - `staying`: the part of the flocks that stay. 0 is none, 1 is all.
  - `kind`: who stays, only read from the first line. Left out: the diving bat.
- `peaks`: the moments it gets busy. `at` and `seconds` say when and how long, `more` is times the usual crowd.
  `moment` is what it begins with: a `ring` that comes out of the ground round the hero, or a `wall` from one side,
  of `count` enemies.
- `rest`: after every peak, for this many seconds, only this part of the crowd comes.
- `peaks_again`: once the list is over, there is a peak every so many seconds.
- `bosses`: `at` is the second it comes, `calm` the part of the others that comes while it's there, `health` times its
  own health. The last one is the one at dawn.
- `hard`: what a hard night does to the crowd, the health, the speed and the damage. 1 is no difference.
- `carrier`: the enemy with a chest. `first` is the second it comes, `every` the seconds between two of them.
- `endless`: from `from_minute` on, every minute adds this part of the health and speed. The speed never
  gets higher than `most_speed` times the normal one, so the hero can still get away.
