// The server of Knoflook Nights. A player is a name and a secret key that only their phone has; there is no email
// address and no password.
//
//   GET    /    is it there?
//   PUT    /me  {"name": "..."}  a new player, or another name. The same key is always the same player, so a phone
//               that got no answer can simply ask again.
//   GET    /me  your name
//   DELETE /me  forgets you, with your scores
//   PUT    /me/scores   {"list": "rush.1", "day": 20800, "points": 499750, "look": "garlic_kid//"}  only your best stays
//   GET    /lists/rush.1/all, /lists/rush.1/week, /lists/daily.1/20800   the best players, and your own place
//   POST   /reports     {"id": "..."}  that player has a rude name
//
// All but the first need "Authorization: Bearer <key>".

import {clean} from "./names.js";
import {SHOWN, readPath, readScore} from "./lists.js";

const ENOUGH_REPORTS = 3;
const HIDDEN = "Secret Garlic";

const KEY = /^[0-9a-f]{64}$/;
const LONGEST_BODY = 1000;
const DAY = 86_400_000;
const HEADERS = {
	"Access-Control-Allow-Origin": "*", // the web page is on another address; there are no cookies
	"Access-Control-Allow-Methods": "GET, PUT, POST, DELETE, OPTIONS",
	"Access-Control-Allow-Headers": "Authorization, Content-Type",
	"Access-Control-Max-Age": "86400",
	"Cache-Control": "no-store",
};

export default {
	async fetch(request, env) {
		try {
			return await answer(request, env);
		} catch (problem) {
			console.error(problem);
			return say(500, {error: "broken"});
		}
	},
};

async function answer(request, env) {
	const path = new URL(request.url).pathname;
	if (request.method === "OPTIONS") return new Response(null, {status: 204, headers: HEADERS});
	if (path === "/" && request.method === "GET") return say(200, {game: "Knoflook Nights"});
	const what = `${request.method} ${path.startsWith("/lists/") ? "/lists" : path}`;
	if (!["/me", "/me/scores", "/reports"].includes(path) && !path.startsWith("/lists/")) return say(404, {error: "unknown"});

	const from = request.headers.get("CF-Connecting-IP") ?? "nobody"; // only to count, never kept
	if (!(await env.REQUESTS.limit({key: from})).success) return say(429, {error: "too_often"});
	const key = (request.headers.get("Authorization") ?? "").replace(/^Bearer /, "");
	if (what === "GET /lists" && key === "") return show(env, path, null); // without a name you can look
	if (!KEY.test(key)) return say(401, {error: "no_key"});
	const hash = await hashOf(key);
	if (what === "PUT /me") return rename(request, env, hash, from);

	const me = await env.DB.prepare("SELECT id, name, is_hidden FROM players WHERE key_hash = ?").bind(hash).first();
	switch (what) {
		case "GET /me":
			return me ? say(200, {id: me.id, name: me.name}) : say(404, {error: "nobody"});
		case "DELETE /me":
			if (me) await forget(env, me.id);
			return say(200, {});
		case "GET /lists":
			return show(env, path, me);
		case "PUT /me/scores":
			return me ? keepScore(request, env, me) : say(404, {error: "nobody"});
		case "POST /reports":
			return me ? report(request, env, me) : say(404, {error: "nobody"});
		default:
			return say(405, {error: "unknown"});
	}
}

/** What came along as JSON, or an answer that says what is wrong with it. */
async function read(request) {
	const text = await request.text();
	if (text.length > LONGEST_BODY) return say(413, {error: "too_long"});
	try {
		return JSON.parse(text) ?? {};
	} catch {
		return say(400, {error: "not_json"});
	}
}

async function forget(env, id) {
	await env.DB.batch([
		env.DB.prepare("DELETE FROM scores WHERE player_id = ?").bind(id),
		env.DB.prepare("DELETE FROM reports WHERE player_id = ?").bind(id),
		env.DB.prepare("DELETE FROM reports WHERE by_id = ?").bind(id),
		env.DB.prepare("DELETE FROM players WHERE id = ?").bind(id),
	]);
}

async function keepScore(request, env, me) {
	const sent = await read(request);
	if (sent instanceof Response) return sent;
	const score = readScore(sent);
	if (score === null) return say(422, {error: "score"});
	const now = Math.floor(Date.now() / 1000);
	await env.DB.batch(score.periods.map((period) => env.DB.prepare(
		"INSERT INTO scores (list, period, player_id, points, look, at) VALUES (?, ?, ?, ?, ?, ?) "
		+ "ON CONFLICT (list, period, player_id) DO UPDATE SET points = excluded.points, look = excluded.look, at = excluded.at "
		+ "WHERE excluded.points > scores.points").bind(score.list, period, me.id, score.points, score.look, now)));
	return say(200, {});
}

async function show(env, path, me) {
	const which = readPath(path);
	if (which === null) return say(404, {error: "unknown"});
	const {list, period} = which;
	const {results} = await env.DB.prepare(
		"SELECT p.id, p.name, p.is_hidden, s.points, s.look FROM scores s JOIN players p ON p.id = s.player_id "
		+ "WHERE s.list = ? AND s.period = ? ORDER BY s.points DESC, s.at, s.player_id LIMIT ?").bind(list, period, SHOWN).all();
	const best = results.map((one, number) => ({
		place: number + 1, id: one.id, name: one.is_hidden ? HIDDEN : one.name, points: one.points, look: one.look,
	}));
	let you = null;
	if (me) {
		you = best.find((one) => one.id === me.id) ?? null;
		const mine = you ? null : await env.DB.prepare(
			"SELECT points, look, at FROM scores WHERE list = ? AND period = ? AND player_id = ?").bind(list, period, me.id).first();
		if (mine) {
			const {above} = await env.DB.prepare("SELECT COUNT(*) AS above FROM scores WHERE list = ?1 AND period = ?2 "
				+ "AND (points > ?3 OR (points = ?3 AND (at < ?4 OR (at = ?4 AND player_id < ?5))))")
				.bind(list, period, mine.points, mine.at, me.id).first();
			you = {place: above + 1, id: me.id, name: me.is_hidden ? HIDDEN : me.name, points: mine.points, look: mine.look};
		}
	}
	return say(200, {best, you, needs_name: Boolean(me?.is_hidden)});
}

async function report(request, env, me) {
	const sent = await read(request);
	if (sent instanceof Response) return sent;
	if (typeof sent.id !== "string" || sent.id === me.id) return say(422, {error: "player"});
	const other = await env.DB.prepare("SELECT id FROM players WHERE id = ?").bind(sent.id).first();
	if (!other) return say(200, {}); // they left
	await env.DB.batch([
		env.DB.prepare("INSERT OR IGNORE INTO reports (player_id, by_id) VALUES (?, ?)").bind(other.id, me.id),
		env.DB.prepare("UPDATE players SET is_hidden = 1 WHERE id = ?1 AND "
			+ "(SELECT COUNT(*) FROM reports WHERE player_id = ?1) >= ?2").bind(other.id, ENOUGH_REPORTS),
	]);
	return say(200, {});
}

async function rename(request, env, hash, from) {
	const sent = await read(request);
	if (sent instanceof Response) return sent;
	const name = clean(sent.name);
	if (name === null) return say(422, {error: "name"});

	const known = await env.DB.prepare("SELECT id, name, is_hidden FROM players WHERE key_hash = ?").bind(hash).first();
	if (known) {
		if (known.name === name && known.is_hidden) return say(422, {error: "name"});
		if (known.name !== name) {
			await env.DB.batch([
				env.DB.prepare("UPDATE players SET name = ?, is_hidden = 0 WHERE id = ?").bind(name, known.id),
				env.DB.prepare("DELETE FROM reports WHERE player_id = ?").bind(known.id),
			]);
		}
		return say(200, {id: known.id, name});
	}
	if (!(await env.NEW_PLAYERS.limit({key: from})).success) return say(429, {error: "too_often"});
	const made = await env.DB.prepare("INSERT INTO players (id, key_hash, name, joined) VALUES (?, ?, ?, ?) "
		+ "ON CONFLICT (key_hash) DO UPDATE SET name = excluded.name RETURNING id, name")
		.bind(crypto.randomUUID(), hash, name, Math.floor(Date.now() / DAY)).first();
	return say(200, made);
}

async function hashOf(key) {
	const bytes = new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(key)));
	return Array.from(bytes, (one) => one.toString(16).padStart(2, "0")).join("");
}

function say(status, what) {
	return Response.json(what, {status, headers: HEADERS});
}
