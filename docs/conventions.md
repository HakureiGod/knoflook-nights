# Conventions

Mostly the same as Knoflook Pond. The full game plan lives in Claude Docs.

## Folders (inside `game/`)

| Folder | What goes in it |
| --- | --- |
| `core/` | Rules and state, without scenes or nodes, so they can be tested |
| `features/` | One folder per part of the game (menus, horde, camera) with its scenes and scripts |
| `data/` | Weapons, charms, enemies and waves as JSON |
| `assets/` | Art, shaders, and later sound |
| `autoloads/` | Scripts that are always loaded; keep them few |
| `tests/` | Automatic tests: every `test_*.gd` runs |

## Code

- Static types everywhere; tabs for indentation; `##` comments on classes and public functions.
- Call down, signal up: a parent calls its children, a child emits a signal.
- Files and folders `snake_case`, classes and nodes `PascalCase`, constants `CONSTANT_CASE`,
  private members `_like_this`, signals in the past tense.
- If a script passes about 300 lines, it probably does two jobs.
- The horde, shots and cloves are lists of numbers, never one node each.

## Version

`MAJOR.MINOR.PATCH-stage`, set only in `game/project.godot` (`config/version`). In alpha, PATCH goes
up with every step or fix and MINOR when a milestone is finished.
