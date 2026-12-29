-- Everything the server knows about a player. key_hash: a hash of the secret key on their phone, never the key itself.
CREATE TABLE players (
	id TEXT PRIMARY KEY,
	key_hash TEXT NOT NULL UNIQUE,
	name TEXT NOT NULL,
	joined INTEGER NOT NULL -- the day, counted from 1970
);
