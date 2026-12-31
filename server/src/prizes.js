// Prizes for the lists of a week, and medals beside the names of the three best for the whole week after it.
//
// A week closes at noon on Monday, server time: by then it is Monday everywhere. After that no score can come in any more, so
// places don't change. Nothing has to happen at that moment: whoever asks gets what they won.

import {WEEKLY, weekOf} from "./lists.js";

const PETALS = [30, 20, 15]; // for the first three
const TOP_TEN = 10;
const EVERYBODY = 3;
const WAITS = 8; // weeks that a prize waits for its player
const DAY = 86_400;
const CLOSES = DAY / 2;

const petalsFor = (place) => PETALS[place - 1] ?? (place <= 10 ? TOP_TEN : EVERYBODY);

/** The last week that is over. */
export function closedWeek(seconds = Date.now() / 1000) {
	return weekOf(Math.floor((seconds - CLOSES) / DAY)) - 1;
}

/** What this player won and no other phone of theirs has: [{week, list, place, petals}]. Only the best of each week. */
export async function claim(env, player, phone) {
	const last = closedWeek();
	// The days of the daily run are much higher numbers than these weeks, but its list is left out to be sure.
	const {results} = await env.DB.prepare("SELECT s.list, s.period AS week, 1 + (SELECT COUNT(*) FROM scores o "
		+ "WHERE o.list = s.list AND o.period = s.period AND (o.points > s.points OR (o.points = s.points "
		+ "AND (o.at < s.at OR (o.at = s.at AND o.player_id < s.player_id))))) AS place "
		+ "FROM scores s WHERE s.player_id = ?1 AND s.period > ?2 AND s.period <= ?3 AND s.list NOT LIKE 'daily.%' "
		+ "AND s.period NOT IN (SELECT week FROM prizes WHERE player_id = ?1) ORDER BY place, s.list")
		.bind(player, last - WAITS, last).all();
	const best = new Map();
	for (const one of results) if (!best.has(one.week)) best.set(one.week, one);
	const answers = await env.DB.batch([
		// When two phones ask at the same moment, the first one gets it.
		...[...best.values()].map((one) => env.DB.prepare(
			"INSERT OR IGNORE INTO prizes (player_id, week, list, place, petals, phone) VALUES (?, ?, ?, ?, ?, ?)")
			.bind(player, one.week, one.list, one.place, petalsFor(one.place), phone)),
		env.DB.prepare("SELECT week, list, place, petals FROM prizes WHERE player_id = ? AND phone = ? AND week > ? ORDER BY week")
			.bind(player, phone, last - WAITS),
	]);
	return answers.at(-1).results;
}

/** The number one of every list in the last week that is over: [{list, id, name, is_hidden, look}]. */
export async function winners(env) {
	const answers = await env.DB.batch(WEEKLY.map((list) => env.DB.prepare("SELECT s.list, p.id, p.name, p.is_hidden, s.look FROM scores s "
		+ "JOIN players p ON p.id = s.player_id WHERE s.list = ? AND s.period = ? ORDER BY s.points DESC, s.at, s.player_id LIMIT 1")
		.bind(list, closedWeek())));
	return answers.flatMap(({results}) => results);
}

/** The medals of these players, from the week before: a Map from their id to 1, 2 or 3. */
export async function medals(env, ids) {
	const found = new Map();
	if (ids.length === 0) return found;
	const week = closedWeek();
	const {results: lists} = await env.DB.prepare("SELECT DISTINCT list FROM scores WHERE period = ? AND list NOT LIKE 'daily.%' "
		+ `AND player_id IN (${ids.map(() => "?").join()})`).bind(week, ...ids).all();
	if (lists.length === 0) return found;
	const answers = await env.DB.batch(lists.map(({list}) => env.DB.prepare(
		"SELECT player_id FROM scores WHERE list = ? AND period = ? ORDER BY points DESC, at, player_id LIMIT 3").bind(list, week)));
	for (const {results} of answers) {
		results.forEach((one, number) => found.set(one.player_id, Math.min(number + 1, found.get(one.player_id) ?? 3)));
	}
	return found;
}
