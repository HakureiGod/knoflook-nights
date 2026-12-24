# Knoflook Nights

Garlic folk against the monsters of the night. A survivors-style game for Android, upright and played
with one thumb, made with Godot 4.8.

Status: **Milestone 0 (crowd and look) is done**: 600 slimes at 60 fps on an Adreno 650 phone, and the
camera with perspective was chosen. **Milestone 1 (the core) is done** too, and
Milestones 0 to 2b and 3a (the dungeon) are done. Now: Milestone 3 (feel), steps 4 (music) and 6 (a friend plays) are
open. Now: Milestone 4 (reasons to return), step 1 of 8.

## Testing on a phone

GitHub builds both at every change to `main`, after the tests pass:

- **Web page:** https://hakureigod.github.io/knoflook-nights/ (quick checks; slower than the app)
- **Android app:** https://github.com/HakureiGod/knoflook-nights/releases/download/test-app/knoflook-nights.apk

The start screen shows the version and build number. The number is the same on the web page and in the app.

### GitHub settings (once)

1. **Settings → Pages → Source:** GitHub Actions.
2. **Settings → Secrets and variables → Actions → New repository secret:** name `ANDROID_SIGNING_KEY`,
   value the one line `password:keystore as base64`. Keep a copy somewhere safe: an app signed with another
   key can't be installed over the old one. Without the secret, only the web page is built.

## Running the game

1. Open Godot 4.8 (standard version, not .NET).
2. Click **Import**, choose `game/project.godot`, then **Import & Edit**.
3. Press **F5**. Tap **Test field**, then drag (or use the arrow keys) to walk.

## Running the tests

From the `game` folder:

```
godot --headless --path . --import
godot --headless --path . -s res://tests/run_tests.gd
```

See `docs/conventions.md` before writing code.

## Art

The look follows the fishing game in Knoflook Idle: its ground tiles, trees, water and night colours. Every
picture is its own file in `game/assets/art/`, so change one and it shows up in the game at the next build.
Places are drawn with letters: see `game/data/places/README.md`.
