// The server of Knoflook Nights. A player is a name and a secret key that only their phone has; there is no email
// address and no password.
//
//   GET    /    is it there?
//   PUT    /me  {"name": "..."}  a new player, or another name. The same key is always the same player, so a phone
//               that got no answer can simply ask again.
//   GET    /me  your name
//   DELETE /me  forgets you
//
// Every /me needs "Authorization: Bearer <key>".

import {clean} from "./names.js";

const KEY = /^[0-9a-f]{64}$/;
const LONGEST_BODY = 1000;
const DAY = 86_400_000;
const HEADERS = {
	"Access-Control-Allow-Origin": "*", // the web page is on another address; there are no cookies
	"Access-Control-Allow-Methods": "GET, PUT, DELETE, OPTIONS",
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
	if (path !== "/me") return say(404, {error: "unknown"});

	const from = request.headers.get("CF-Connecting-IP") ?? "nobody"; // only to count, never kept
	if (!(await env.REQUESTS.limit({key: from})).success) return say(429, {error: "too_often"});
	const key = (request.headers.get("Authorization") ?? "").replace(/^Bearer /, "");
	if (!KEY.test(key)) return say(401, {error: "no_key"});
	const hash = await hashOf(key);

	switch (request.method) {
		case "GET": {
			const player = await env.DB.prepare("SELECT id, name FROM players WHERE key_hash = ?").bind(hash).first();
			return player ? say(200, player) : say(404, {error: "nobody"});
		}
		case "PUT":
			return rename(request, env, hash, from);
		case "DELETE":
			await env.DB.prepare("DELETE FROM players WHERE key_hash = ?").bind(hash).run();
			return say(200, {});
		default:
			return say(405, {error: "unknown"});
	}
}

async function rename(request, env, hash, from) {
	const text = await request.text();
	if (text.length > LONGEST_BODY) return say(413, {error: "too_long"});
	let wanted;
	try {
		wanted = JSON.parse(text)?.name;
	} catch {
		return say(400, {error: "not_json"});
	}
	const name = clean(wanted);
	if (name === null) return say(422, {error: "name"});

	const known = await env.DB.prepare("UPDATE players SET name = ? WHERE key_hash = ? RETURNING id, name")
		.bind(name, hash).first();
	if (known) return say(200, known);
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
