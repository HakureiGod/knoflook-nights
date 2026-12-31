-- Who is in which village now, so friends come together. Gone as soon as they leave.
CREATE TABLE visits (
	player_id TEXT PRIMARY KEY,
	village INTEGER NOT NULL,
	at INTEGER NOT NULL
) WITHOUT ROWID;
