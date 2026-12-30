-- One petal from a friend to a friend, once a day: see src/gifts.js. phone: a hash of the key of the phone that got the
-- letter, or '' while it waits. Only that phone may ask again, in case the answer got lost.
CREATE TABLE gifts (
	to_id TEXT NOT NULL,
	day INTEGER NOT NULL, -- days from 1970
	from_id TEXT NOT NULL,
	phone TEXT NOT NULL DEFAULT '',
	PRIMARY KEY (to_id, day, from_id)
);
CREATE INDEX gifts_from ON gifts (from_id, day);
