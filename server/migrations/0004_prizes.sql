-- The prizes a player got, one for each week: see src/prizes.js. phone: a hash of the key of the phone that got the
-- letter. Only that one may ask again, in case the answer got lost.
CREATE TABLE prizes (
	player_id TEXT NOT NULL,
	week INTEGER NOT NULL,
	list TEXT NOT NULL,
	place INTEGER NOT NULL,
	petals INTEGER NOT NULL,
	phone TEXT NOT NULL,
	PRIMARY KEY (player_id, week)
);
