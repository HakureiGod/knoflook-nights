# Knoflook Nights

Garlic folk against the monsters of the night. A survivors-style game for Android, upright and played
with one thumb, made with Godot 4.8.

Status: Greenwood, the Old Mine, Misty Marsh and the village are in the game, with a daily run, a boss rush, lists, friends
and prizes. Next: more places, weapons and items. Still open: music, and the Play Store. The full plan is in Claude Docs.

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
3. In the same place, `CLOUDFLARE_API_TOKEN` (Workers Scripts: Edit, D1: Edit, Account Settings: Read) and
   `CLOUDFLARE_ACCOUNT_ID`, for the server.
4. `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET`, for signing in with Google: an OAuth client of the type "Web application"
   that has `https://knoflook-nights.knofnights.workers.dev/google/back` as its redirect address.

## The server

`server/` is a small Cloudflare Worker with a database, for everything online. It keeps a name, a random number, a
hash of the phone's secret key, the day somebody joined, their
best scores and the prizes they got, their friends and a code for those; no email addresses. For who
signs in with Google it also keeps the number of that account, and nothing else about it. The nights work without it.
The village, where players see each other, is in `src/village.js` (the game's side: `game/features/village/visit.gd`); it only remembers who is there until they leave.
From that folder: `npm ci` and `npm test`. GitHub puts it online after the tests, at every change to `main`.

## Running the game

1. Open Godot 4.8 (standard version, not .NET).
2. Click **Import**, choose `game/project.godot`, then **Import & Edit**.
3. Press **F5**. Tap **Play**, then drag (or use the arrow keys) to walk. Tap the version number a few times to turn
   on the test buttons.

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
