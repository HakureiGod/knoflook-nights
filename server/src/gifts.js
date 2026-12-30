// Gifts: a golden petal a day to each of your friends. It costs nothing, so there is a limit to what somebody can get.

import {today} from "./lists.js";

const PETALS = 1;
const MOST = 5; // gifts that somebody can get on one day
const WAITS = 14; // days that a gift waits for its player

/** To one friend, or to "all" that can still get one: "given", "already", "they_full" or "gone". */
export async function give(env, id, to) {
	const day = today();
	const [, {meta}] = await env.DB.batch([
		env.DB.prepare("DELETE FROM gifts WHERE from_id = ? AND day <= ?").bind(id, day - WAITS),
		// The primary key takes care of once a day, also for somebody who was removed and came back.
		env.DB.prepare("INSERT OR IGNORE INTO gifts (to_id, day, from_id) SELECT f.friend_id, ?2, ?1 FROM friends f "
			+ "WHERE f.player_id = ?1 AND (?3 = 'all' OR f.friend_id = ?3) "
			+ "AND (SELECT COUNT(*) FROM gifts g WHERE g.to_id = f.friend_id AND g.day = ?2) < ?4").bind(id, day, to, MOST),
	]);
	if (meta.changes > 0) return "given";
	const {friends, given} = await env.DB.prepare("SELECT (SELECT COUNT(*) FROM friends WHERE player_id = ?1 AND (?3 = 'all' OR friend_id = ?3)) AS friends, "
		+ "(SELECT COUNT(*) FROM gifts WHERE from_id = ?1 AND day = ?2 AND (?3 = 'all' OR to_id = ?3)) AS given").bind(id, day, to).first();
	return friends === 0 ? "gone" : given >= friends ? "already" : "they_full";
}

/** Whom you gave something today: a Set of ids. */
export async function givenToday(env, id) {
	const {results} = await env.DB.prepare("SELECT to_id FROM gifts WHERE from_id = ? AND day = ?").bind(id, today()).all();
	return new Set(results.map((one) => one.to_id));
}

/** What came for this player and no other phone of theirs has: [{day, id, name, look, petals, is_hidden}]. */
export async function unpack(env, id, phone) {
	const since = today() - WAITS;
	const [, {results}] = await env.DB.batch([
		env.DB.prepare("UPDATE gifts SET phone = ? WHERE to_id = ? AND phone = '' AND day > ?").bind(phone, id, since),
		env.DB.prepare("SELECT g.day, p.id, p.name, p.look, p.is_hidden FROM gifts g CROSS JOIN players p ON p.id = g.from_id "
			+ "WHERE g.to_id = ? AND g.phone = ? AND g.day > ? ORDER BY g.day, p.id").bind(id, phone, since),
	]);
	return results.map((one) => ({...one, petals: PETALS}));
}

/** Two players become one, before the first of them is forgotten. */
export function moveGifts(env, from, to) {
	return [
		"UPDATE OR IGNORE gifts SET to_id = ?2 WHERE to_id = ?1 AND from_id != ?2",
		"UPDATE OR IGNORE gifts SET from_id = ?2 WHERE from_id = ?1 AND to_id != ?2",
	].map((step) => env.DB.prepare(step).bind(from, to));
}
