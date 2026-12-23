# Places

One JSON file per place: a recipe from which the game makes a world without an end, new every night
(`core/endless_map.gd`). Copy `greenwood.json`, change the numbers, and you have another place.

| Part | What it does |
| --- | --- |
| `paths` | `apart`: metres between crossings; `right`, `down`: how often a path goes on that way (0 to 1); `wide`, `bend`: metres |
| `ponds` | `apart`: at most one pond in every square of this many metres; `share`: how many of those have one; `smallest`, `largest`: metres. Ponds never touch, so there is always a way around |
| `groves` | `size`: metres; `from`: higher means fewer groves; `inside`, `outside`: how many squares have a tree |
| `trees`, `small` | letters and how often each one comes; `small_share`: how many squares have something small |

| Letter | | Letter | |
| --- | --- | --- | --- |
| `o w m y e` | oak, willow, maple, yew, elder tree | `r` `s` | rock, stump |
| `u` `g` | bush, tuft | `f` | flower |
| `a` `b` | small grass | | |
