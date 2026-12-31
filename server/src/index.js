// The server of Knoflook Nights. A player is a name and a secret key that only their phone has; there is no email
// address and no password. Who signs in with Google can have more phones, each with its own key (see google.js).
//
//   GET    /    is it there?
//   PUT    /me  {"name": "..."}  a new player, or another name. The same key is always the same player, so a phone
//               that got no answer can simply ask again.
//   GET    /me  your name, and whether you signed in with Google
//   DELETE /me  forgets you, with your scores
//   PUT    /me/scores   {"list": "rush.1", "day": 20800, "points": 499750, "look": "garlic_kid//"}  only your best stays
//   GET    /lists/rush.1/all, /lists/rush.1/week, /lists/daily.1/20800   the best players, and your own place
//   POST   /me/prizes   {"prizes": [{"week", "list", "place", "petals"}]}  what you won; only who signed in with Google
//   GET    /me/friends  {"code", "friends", "asked", "waiting", "gifts"}: see friends.js. The next four answer the same, with a "result"
//   POST   /me/friends  {"code": "K7M4QX"}  asks whoever has that code
//   POST   /me/friends  {"id": "..."}  asks somebody who is in the same village now
//   PUT    /me/friends  {"id": "...", "yes": true}  to somebody who asked you
//   DELETE /me/friends  {"id": "..."}  for both of you
//   POST   /me/gifts    {"id": "..."}  a petal for that friend, or for "all" of them; once a day
//   GET    /lists/rush.1/all/friends  and all other lists: only your friends and you
//   POST   /reports     {"id": "..."}  that player has a rude name
//   POST   /google      an address to open in the browser, to sign in
//   GET    /google      {"result": "done", "name": "..."}  how that went: waiting, done, new (choose a name), other, failed, none
//
//   GET    /winners     the number one of every list last week, for the statue in the village; without a name too
//   GET    /village     a line to a village with other players: see village.js
//
// All but the first, and the pages of Google, need "Authorization: Bearer <key>".

import {clean} from "./names.js";
import {begin, browse, cleanUp, forget, hasGoogle, result} from "./google.js";
import {MOST, answer as answerFriend, ask, askThere, everybody, remove} from "./friends.js";
import {give} from "./gifts.js";
import {SHOWN, readPath, readScore} from "./lists.js";
import {claim, closedWeek, medals, winners} from "./prizes.js";
import {Village, readKey, visit} from "./village.js";

export {Village};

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
	if (!["/me", "/me/scores", "/me/prizes", "/me/friends", "/me/gifts", "/reports", "/google", "/village", "/winners"].includes(path) && !/^\/(lists|google)\//.test(path)) return say(404, {error: "unknown"});

	const from = request.headers.get("CF-Connecting-IP") ?? "nobody"; // only to count, never kept
	if (!(await env.REQUESTS.limit({key: from})).success) return say(429, {error: "too_often"});
	if (path.startsWith("/google/")) return browse(request, env);
	if (what === "GET /winners") {
		return say(200, {winners: (await winners(env)).map((one) => ({list: one.list, id: one.id, name: one.is_hidden ? HIDDEN : one.name, look: one.look}))});
	}
	const key = path === "/village" ? readKey(request.headers.get("Sec-WebSocket-Protocol"))
		: (request.headers.get("Authorization") ?? "").replace(/^Bearer /, "");
	if (what === "GET /lists" && key === "") return show(env, path, null); // without a name you can look
	if (!KEY.test(key)) return say(401, {error: "no_key"});
	const hash = await hashOf(key);
	if (what === "PUT /me") return rename(request, env, hash, from);

	const me = await find(env, hash);
	switch (what) {
		case "GET /me":
			return me ? say(200, about(me)) : say(404, {error: "nobody"});
		case "DELETE /me":
			if (me) await env.DB.batch(forget(env, me.id)); // on all their phones
			return say(200, {});
		case "GET /village":
			return me ? visit(request, env, {id: me.id, name: me.is_hidden ? HIDDEN : me.name}, (await medals(env, [me.id])).get(me.id) ?? 0)
				: say(404, {error: "nobody"});
		case "GET /lists":
			return show(env, path, me);
		case "PUT /me/scores":
			return me ? keepScore(request, env, me) : say(404, {error: "nobody"});
		case "POST /me/prizes":
			return me ? say(200, {prizes: me.google ? await claim(env, me.id, hash) : []}) : say(404, {error: "nobody"});
		case "GET /me/friends":
			return me ? say(200, await everybody(env, me.id, hash)) : say(404, {error: "nobody"});
		case "POST /me/friends":
		case "PUT /me/friends":
		case "DELETE /me/friends":
		case "POST /me/gifts":
			return me ? changeFriends(request, env, me, what, hash) : say(404, {error: "nobody"});
		case "POST /reports":
			return me ? report(request, env, me) : say(404, {error: "nobody"});
		case "POST /google":
			return hasGoogle(env) ? say(200, await begin(request, env, hash)) : say(503, {error: "no_google"});
		case "GET /google":
			return say(200, {result: await result(env, hash), name: me?.name ?? ""});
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

/** The player with this phone. */
function find(env, hash) {
	return env.DB.prepare("SELECT id, name, is_hidden, google FROM players "
		+ "WHERE key_hash = ?1 OR id = (SELECT player_id FROM phones WHERE key_hash = ?1)").bind(hash).first();
}

const about = (me) => ({id: me.id, name: me.name, google: Boolean(me.google)});

async function changeFriends(request, env, me, what, hash) {
	const sent = await read(request);
	if (sent instanceof Response) return sent;
	if (what !== "POST /me/friends" && typeof sent.id !== "string") return say(422, {error: "player"});
	const steps = {
		"POST /me/friends": () => typeof sent.id === "string" ? askThere(env, me.id, sent.id) : ask(env, me.id, sent.code),
		"PUT /me/friends": () => answerFriend(env, me.id, sent.id, sent.yes === true),
		"DELETE /me/friends": () => remove(env, me.id, sent.id),
		"POST /me/gifts": () => give(env, me.id, sent.id),
	};
	const done = await steps[what]();
	return say(200, {...await everybody(env, me.id, hash), result: done});
}

async function keepScore(request, env, me) {
	const sent = await read(request);
	if (sent instanceof Response) return sent;
	const score = readScore(sent);
	if (score === null) return say(422, {error: "score"});
	const now = Math.floor(Date.now() / 1000);
	const closed = closedWeek();
	const periods = score.periods.filter((period) => !score.isOfWeek(period) || period > closed); // too late for that week
	await env.DB.batch([env.DB.prepare("UPDATE players SET look = ?1 WHERE id = ?2 AND look != ?1").bind(score.look, me.id),
		...periods.map((period) => env.DB.prepare(
		"INSERT INTO scores (list, period, player_id, points, look, at) VALUES (?, ?, ?, ?, ?, ?) "
		+ "ON CONFLICT (list, period, player_id) DO UPDATE SET points = excluded.points, look = excluded.look, at = excluded.at "
		+ "WHERE excluded.points > scores.points").bind(score.list, period, me.id, score.points, score.look, now))]);
	return say(200, {});
}

async function show(env, path, me) {
	const which = readPath(path);
	if (which === null) return say(404, {error: "unknown"});
	const {list, period, isOfFriends} = which;
	if (isOfFriends && !me) return say(200, {best: [], you: null, needs_name: false});
	const {results} = await (isOfFriends ? env.DB.prepare("SELECT p.id, p.name, p.is_hidden, s.points, s.look "
		+ "FROM (SELECT friend_id AS id FROM friends WHERE player_id = ?1 UNION SELECT ?1) f "
		+ "CROSS JOIN scores s ON s.player_id = f.id AND s.list = ?2 AND s.period = ?3 JOIN players p ON p.id = f.id "
		+ "ORDER BY s.points DESC, s.at, s.player_id LIMIT ?4").bind(me.id, list, period, MOST + 1) : env.DB.prepare(
		"SELECT p.id, p.name, p.is_hidden, s.points, s.look FROM scores s JOIN players p ON p.id = s.player_id "
		+ "WHERE s.list = ? AND s.period = ? ORDER BY s.points DESC, s.at, s.player_id LIMIT ?").bind(list, period, SHOWN)).all();
	const best = results.map((one, number) => ({
		place: number + 1, id: one.id, name: one.is_hidden ? HIDDEN : one.name, points: one.points, look: one.look,
	}));
	let you = null;
	if (me) {
		you = best.find((one) => one.id === me.id) ?? null;
		const mine = you || isOfFriends ? null : await env.DB.prepare(
			"SELECT points, look, at FROM scores WHERE list = ? AND period = ? AND player_id = ?").bind(list, period, me.id).first();
		if (mine) {
			const {above} = await env.DB.prepare("SELECT COUNT(*) AS above FROM scores WHERE list = ?1 AND period = ?2 "
				+ "AND (points > ?3 OR (points = ?3 AND (at < ?4 OR (at = ?4 AND player_id < ?5))))")
				.bind(list, period, mine.points, mine.at, me.id).first();
			you = {place: above + 1, id: me.id, name: me.is_hidden ? HIDDEN : me.name, points: mine.points, look: mine.look};
		}
	}
	const won = await medals(env, [...new Set([...best, ...(you ? [you] : [])].map((one) => one.id))]);
	for (const one of [...best, ...(you ? [you] : [])]) {
		if (won.has(one.id)) one.medal = won.get(one.id);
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

	const known = await find(env, hash);
	if (known) {
		if (known.name === name && known.is_hidden) return say(422, {error: "name"});
		if (known.name !== name) {
			await env.DB.batch([
				env.DB.prepare("UPDATE players SET name = ?, is_hidden = 0 WHERE id = ?").bind(name, known.id),
				env.DB.prepare("DELETE FROM reports WHERE player_id = ?").bind(known.id),
			]);
		}
		return say(200, about({...known, name}));
	}
	if (!(await env.NEW_PLAYERS.limit({key: from})).success) return say(429, {error: "too_often"});
	// Whoever was at Google just before gets it along with the name.
	const [, {results: [made]}] = await env.DB.batch([
		cleanUp(env),
		env.DB.prepare("INSERT INTO players (id, key_hash, name, joined, google) VALUES (?1, ?2, ?3, ?4, "
			+ "(SELECT google FROM signins WHERE key_hash = ?2 AND google NOT IN (SELECT google FROM players WHERE google IS NOT NULL))) "
			+ "ON CONFLICT (key_hash) DO UPDATE SET name = excluded.name RETURNING id, name, google")
			.bind(crypto.randomUUID(), hash, name, Math.floor(Date.now() / DAY)),
		env.DB.prepare("DELETE FROM signins WHERE key_hash = ? AND result = 'new'").bind(hash),
	]);
	return say(200, about(made));
}

async function hashOf(key) {
	const bytes = new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(key)));
	return Array.from(bytes, (one) => one.toString(16).padStart(2, "0")).join("");
}

function say(status, what) {
	return Response.json(what, {status, headers: HEADERS});
}
