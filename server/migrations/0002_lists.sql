-- The best of each player in every list. period: a day, a week, or 0 for all time. points: more is better, see
-- src/lists.js. look: who they played as, with their hat and colour.
CREATE TABLE scores (
	list TEXT NOT NULL,
	period INTEGER NOT NULL,
	player_id TEXT NOT NULL,
	points INTEGER NOT NULL,
	look TEXT NOT NULL,
	at INTEGER NOT NULL, -- seconds from 1970; with the same points, whoever was first stands higher
	PRIMARY KEY (list, period, player_id)
);
CREATE INDEX scores_in_order ON scores (list, period, points DESC, at);
CREATE INDEX scores_of_player ON scores (player_id);

-- Who found whose name rude. Enough of them hide it, until its player chooses another one.
CREATE TABLE reports (
	player_id TEXT NOT NULL,
	by_id TEXT NOT NULL,
	PRIMARY KEY (player_id, by_id)
);
CREATE INDEX reports_by ON reports (by_id);
ALTER TABLE players ADD COLUMN is_hidden INTEGER NOT NULL DEFAULT 0;
