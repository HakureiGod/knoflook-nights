# Places

One JSON file per place: a recipe from which the game makes a world, new every night
(`core/world_map.gd`). Copy `greenwood.json`, change the numbers, and you have another place.

| Part | What it does |
| --- | --- |
| `size` | metres from one side to the other (`core/edge.gd`). Beyond it is forest, rock or open water |
| `paths` | `apart`: metres between crossings; `right`, `down`: how often a path goes on that way (0 to 1); `wide`, `bend`: metres |
| `ponds` | `apart`: at most one pond in every square of this many metres; `share`: how many of those have one; `smallest`, `largest`: metres. Ponds never touch, so there is always a way around |
| `groves` | `size`: metres; `from`: higher means fewer groves; `inside`, `outside`: how many squares have a tree |
| `trees`, `small` | letters and how often each one comes; `small_share`: how many squares have something small |

| Letter | | Letter | |
| --- | --- | --- | --- |
| `o w m y e` | oak, willow, maple, yew, elder tree | `r` `s` | rock, stump |
| `u` `g` | bush, tuft | `f` | flower |
| `a` `b` | small grass | | |

## A mine

A recipe with `caves` is the inside of a mountain (`core/caves.gd`): `mine.json`.

| Part | What it does |
| --- | --- |
| `caves` | `apart`: metres between the caves; `smallest`, `largest`: metres |
| `tunnels` | `right`, `down`: how often one goes on that way (0 to 1); `narrowest`, `widest`, `bend`: metres |
| `lamps`, `crystals` | how many of the squares of 8 by 8 metres have one (0 to 1) |

| Letter | | Letter | |
| --- | --- | --- | --- |
| `h` `i` | boulder, pebbles | `j` `k` | mushrooms, old planks |

## A marsh

A recipe with `shallows` has water you can wade through, walkways over it, and fog banks: `marsh.json`.

| Part | What it does |
| --- | --- |
| `look` | the folder in `assets/art` with its own ground |
| `shallows` | `wide`: metres of shallow water round every pond; `from`: higher means fewer pools; `size`: metres |
| `in_shallows`, `on_deep` | what grows there: `share` of the squares, and `kinds` as in `small` |

| Letter | | Letter | |
| --- | --- | --- | --- |
| `d` `q` | dead tree, log | `G` `V` | green and purple glowing mushroom |
| `R` `l` | reeds, lily pad | `t` `n` | tuft, blades |

## A village

A recipe with `built` always gives the same world, and there are no nights in it: `village.json`. All places are
metres from the stump where you sit: to the right, and down.

| Part | What it does |
| --- | --- |
| `seed` | the luck for its trees and flowers |
| `squares`, `roads` | bare earth: `[x, y, radius]` and `[from x, from y, to x, to y]` |
| `ponds_at` | circles of water: `[x, y, radius]`. Together they are one pond, right of and below the stump |
| `built` | `[picture in assets/art/village, x, y]`: where the middle of its foot is |
| `ball` | where the ball lies: `[x, y]`. It can go in a `goal` from below |
| `takes` | how many squares each picture takes: wide, deep. You can't walk there |
| `statue`, `board` | in `built` too; when you stand close, a button appears |
| `stops` | where the people stand still: `[x, y, 1 to look right or -1 for left]` |

The waves of a place have the same name, in `data/waves`.
