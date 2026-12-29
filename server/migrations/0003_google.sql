-- Signing in with Google. google: the number Google gives an account, always the same for this game. Nothing else is
-- asked or kept: no name, no email address.
ALTER TABLE players ADD COLUMN google TEXT;
CREATE UNIQUE INDEX players_by_google ON players (google);

-- The other phones of a player who signed in; the first one is in players.
CREATE TABLE phones (
	key_hash TEXT PRIMARY KEY,
	player_id TEXT NOT NULL
);
CREATE INDEX phones_of_player ON phones (player_id);

-- Those who are at Google right now, one for each phone. They are thrown away after an hour.
CREATE TABLE signins (
	key_hash TEXT PRIMARY KEY,
	state TEXT NOT NULL UNIQUE,
	verifier TEXT NOT NULL,
	word TEXT NOT NULL,
	result TEXT NOT NULL, -- waiting, busy, done, new, other or failed
	google TEXT, -- only for "new": who has to choose a name first
	at INTEGER NOT NULL -- seconds from 1970
);
CREATE INDEX signins_by_time ON signins (at);
