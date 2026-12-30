-- Friends. code: what you give to somebody else so they can ask you; made when you first need it. look: who they played
-- as the last time, with their hat and colour.
ALTER TABLE players ADD COLUMN code TEXT;
CREATE UNIQUE INDEX players_by_code ON players (code);
ALTER TABLE players ADD COLUMN look TEXT NOT NULL DEFAULT '';

-- Two rows for every pair, one from each side.
CREATE TABLE friends (
	player_id TEXT NOT NULL,
	friend_id TEXT NOT NULL,
	PRIMARY KEY (player_id, friend_id)
);

-- Who asked whom and has no yes yet. Who got a no isn't told, and their question doesn't come again.
CREATE TABLE asked (
	to_id TEXT NOT NULL,
	from_id TEXT NOT NULL,
	is_refused INTEGER NOT NULL DEFAULT 0,
	at INTEGER NOT NULL, -- seconds from 1970
	PRIMARY KEY (to_id, from_id)
);
CREATE INDEX asked_by ON asked (from_id);
