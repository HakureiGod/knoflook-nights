// Friends: you give somebody your code, they ask you with it, and you say yes. Nobody can write anything to anybody.

import {givenToday, unpack} from "./gifts.js";
import {medals} from "./prizes.js";

export const MOST = 50; // friends, and just as many questions
export const HERE_TOO_LONG = 12 * 3600; // seconds; nobody stays that long, so the server missed their goodbye
const HIDDEN = "Secret Garlic";
const LETTERS = "23456789BCDFGHJKMNPQRSTVWXYZ"; // none that look alike, and no vowels, so no words either
const LENGTH = 6;

const now = () => Math.floor(Date.now() / 1000);

/** The code as it is kept, or null: "k7m-4qx" and "K7M 4QX" are the same. */
export function readCode(text) {
	const code = typeof text === "string" && text.length < 20 ? text.toUpperCase().replace(/[^A-Z0-9]/g, "") : "";
	return code.length === LENGTH && [...code].every((letter) => LETTERS.includes(letter)) ? code : null;
}

const newCode = () => {
	let code = "";
	while (code.length < LENGTH) {
		const [one] = crypto.getRandomValues(new Uint8Array(1));
		if (one < 252) code += LETTERS[one % LETTERS.length]; // 252 is 9 times 28, so every letter is as likely
	}
	return code;
};

async function codeOf(env, id) {
	for (let tries = 0; tries < 5; tries++) {
		const {code} = await env.DB.prepare("SELECT code FROM players WHERE id = ?").bind(id).first();
		if (code) return code;
		await env.DB.prepare("UPDATE OR IGNORE players SET code = ? WHERE id = ? AND code IS NULL").bind(newCode(), id).run();
	}
	throw new Error("no free code");
}

/** Your code, your friends with their best nights, who asked you, whom you asked, and the gifts for this phone. */
export async function everybody(env, id, phone) {
	const code = await codeOf(env, id);
	const [friends, nights, asked, waiting] = (await env.DB.batch([
		env.DB.prepare("SELECT p.id, p.name, p.is_hidden, p.look FROM friends f CROSS JOIN players p ON p.id = f.friend_id "
			+ "WHERE f.player_id = ? ORDER BY p.name COLLATE NOCASE, p.id").bind(id),
		env.DB.prepare("SELECT s.player_id, s.list, s.points, s.look FROM friends f CROSS JOIN scores s ON s.player_id = f.friend_id "
			+ "AND s.period = 0 WHERE f.player_id = ? ORDER BY s.at").bind(id),
		env.DB.prepare("SELECT p.id, p.name, p.is_hidden, a.at FROM asked a CROSS JOIN players p ON p.id = a.from_id "
			+ "WHERE a.to_id = ? AND a.is_refused = 0 ORDER BY a.at DESC").bind(id),
		env.DB.prepare("SELECT p.id, p.name, p.is_hidden FROM asked a CROSS JOIN players p ON p.id = a.to_id "
			+ "WHERE a.from_id = ? ORDER BY a.at DESC").bind(id),
	])).map((answer) => answer.results);
	const won = await medals(env, friends.map((one) => one.id));
	const given = await givenToday(env, id);
	const gifts = await unpack(env, id, phone);
	const about = (one) => ({id: one.id, name: one.is_hidden ? HIDDEN : one.name});
	return {
		code,
		friends: friends.map((one) => {
			const own = nights.filter((night) => night.player_id === one.id);
			return {...about(one), look: one.look || own.at(-1)?.look || "", medal: won.get(one.id) ?? 0, given: given.has(one.id),
				nights: Object.fromEntries(own.map((night) => [night.list, night.points]))};
		}),
		asked: asked.map((one) => ({...about(one), at: one.at})),
		waiting: waiting.map(about),
		gifts: gifts.map((one) => ({...about(one), look: one.look, day: one.day, petals: one.petals})),
	};
}

const count = async (env, sql, ...values) => (await env.DB.prepare(`SELECT COUNT(*) AS many FROM ${sql}`).bind(...values).first()).many;
const friendsOf = (env, id) => count(env, "friends WHERE player_id = ?", id);

/** Asks whoever has this code: "asked", "friends", "code", "self", "full" or "they_busy". */
export async function ask(env, id, text) {
	const code = readCode(text);
	const other = code ? await env.DB.prepare("SELECT id FROM players WHERE code = ?").bind(code).first() : null;
	return other ? askPlayer(env, id, other) : "code";
}

/** Whether both are in the same village now: see village.js. */
async function areTogether(env, one, other) {
	const {many} = await env.DB.prepare("SELECT COUNT(*) AS many FROM visits a JOIN visits b ON b.village = a.village "
		+ "WHERE a.player_id = ? AND b.player_id = ? AND MIN(a.at, b.at) > ?").bind(one, other, now() - HERE_TOO_LONG).first();
	return many > 0;
}

/** The same without a code, for somebody you meet in the village: or "left". */
export async function askThere(env, id, other) {
	return await areTogether(env, id, other) ? askPlayer(env, id, {id: other}) : "left";
}

async function askPlayer(env, id, other) {
	if (other.id === id) return "self";
	if (await count(env, "friends WHERE player_id = ? AND friend_id = ?", id, other.id)) return "friends";
	if (await count(env, "asked WHERE to_id = ? AND from_id = ?", id, other.id)) return answer(env, id, other.id, true); // they asked already
	if (await friendsOf(env, id) + await count(env, "asked WHERE from_id = ?", id) >= MOST) return "full";
	if (await count(env, "asked WHERE to_id = ? AND is_refused = 0", other.id) >= MOST) return "they_busy";
	await env.DB.prepare("INSERT OR IGNORE INTO asked (to_id, from_id, at) VALUES (?, ?, ?)").bind(other.id, id, now()).run();
	return "asked";
}

/** Yes or no to somebody who asked: "friends", "refused", "gone", "full" or "they_busy". */
export async function answer(env, id, from, isYes) {
	if (!await count(env, "asked WHERE to_id = ? AND from_id = ?", id, from)) {
		return await count(env, "friends WHERE player_id = ? AND friend_id = ?", id, from) ? "friends" : "gone";
	}
	if (!isYes) {
		await env.DB.prepare("UPDATE asked SET is_refused = 1 WHERE to_id = ? AND from_id = ?").bind(id, from).run();
		return "refused";
	}
	if (await friendsOf(env, id) >= MOST) return "full";
	if (await friendsOf(env, from) >= MOST) return "they_busy";
	await env.DB.batch([
		env.DB.prepare("INSERT OR IGNORE INTO friends (player_id, friend_id) VALUES (?1, ?2), (?2, ?1)").bind(id, from),
		env.DB.prepare("DELETE FROM asked WHERE (to_id = ?1 AND from_id = ?2) OR (to_id = ?2 AND from_id = ?1)").bind(id, from),
	]);
	return "friends";
}

/** No longer friends, for both of them; or you take your question back. */
export async function remove(env, id, other) {
	await env.DB.batch([
		env.DB.prepare("DELETE FROM friends WHERE (player_id = ?1 AND friend_id = ?2) OR (player_id = ?2 AND friend_id = ?1)").bind(id, other),
		env.DB.prepare("DELETE FROM asked WHERE to_id = ? AND from_id = ? AND is_refused = 0").bind(other, id),
	]);
	return "removed";
}

/** Two players become one: the friends of the second one come along. */
export function move(env, from, to) {
	return [
		"INSERT OR IGNORE INTO friends (player_id, friend_id) SELECT ?2, friend_id FROM friends WHERE player_id = ?1 AND friend_id != ?2",
		"INSERT OR IGNORE INTO friends (player_id, friend_id) SELECT player_id, ?2 FROM friends WHERE friend_id = ?1 AND player_id != ?2",
		"INSERT OR IGNORE INTO asked (to_id, from_id, is_refused, at) SELECT ?2, from_id, is_refused, at FROM asked WHERE to_id = ?1 "
			+ "AND from_id != ?2 AND from_id NOT IN (SELECT friend_id FROM friends WHERE player_id = ?2)",
		"INSERT OR IGNORE INTO asked (to_id, from_id, is_refused, at) SELECT to_id, ?2, is_refused, at FROM asked WHERE from_id = ?1 "
			+ "AND to_id != ?2 AND to_id NOT IN (SELECT friend_id FROM friends WHERE player_id = ?2)",
	].map((step) => env.DB.prepare(step).bind(from, to));
}
