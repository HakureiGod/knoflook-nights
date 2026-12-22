# Knoflook Nights

Garlic folk against the monsters of the night. A survivors-style game for Android, upright and played
with one thumb, made with Godot 4.8.

Status: **Milestone 0 (crowd and look)**, step 1 of 5.

## Running the game

1. Open Godot 4.8 (standard version, not .NET).
2. Click **Import**, choose `game/project.godot`, then **Import & Edit**.
3. Press **F5**. You should see the title and the version number.

## Running the tests

From the `game` folder:

```
godot --headless --path . --import
godot --headless --path . -s res://tests/run_tests.gd
```

See `docs/conventions.md` before writing code.
