// Signing in with Google, so a player keeps their name and scores on another phone.
//
//   1. The game asks POST /google and gets an address and two words, which it shows.
//   2. That address opens in the browser and shows the same words. So nobody can send you a link that lets THEIR game
//      in as you: your own game has to show those words.
//   3. "Yes" goes to Google with a cookie that only this browser has; Google sends you back to /google/back.
//   4. The server asks Google itself which account it was. Meanwhile the game asks GET /google how it went.

import {move} from "./friends.js";
import {moveGifts} from "./gifts.js";

const LASTS = 600; // seconds
const KEPT = 3600;
const COOKIE = "__Host-nights";
const STATE = /^[0-9a-f]{64}$/;
const COLOURS = ["Red", "Blue", "Green", "Golden", "Purple", "Orange", "Pink", "White", "Silver", "Grey", "Brown", "Black"];
const THINGS = ["Garlic", "Frog", "Mole", "Bat", "Owl", "Lantern", "Pumpkin", "Candle", "Mushroom", "Leek", "Onion", "Shovel",
	"Moon", "Star", "Cloud", "Tree", "Toad", "Spider", "Ghost", "Crown", "Boot", "Hat", "Kettle", "Turnip"];

export const hasGoogle = (env) => Boolean(env.GOOGLE_CLIENT_ID && env.GOOGLE_CLIENT_SECRET);
const now = () => Math.floor(Date.now() / 1000);
const hex = (bytes) => Array.from(bytes, (one) => one.toString(16).padStart(2, "0")).join("");
const random = (size) => crypto.getRandomValues(new Uint8Array(size));
const pick = (list) => list[crypto.getRandomValues(new Uint32Array(1))[0] % list.length];
const base64url = (bytes) => btoa(String.fromCharCode(...bytes)).replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");

/** Makes room for a new visit to Google: {url, word}. */
export async function begin(request, env, keyHash) {
	const state = hex(random(32));
	const word = `${pick(COLOURS)} ${pick(THINGS)}`;
	await env.DB.batch([
		cleanUp(env),
		env.DB.prepare("INSERT OR REPLACE INTO signins (key_hash, state, verifier, word, result, at) VALUES (?, ?, ?, ?, 'waiting', ?)")
			.bind(keyHash, state, hex(random(32)), word, now()),
	]);
	return {url: `${new URL(request.url).origin}/google/go?s=${state}`, word};
}

export function cleanUp(env) {
	return env.DB.prepare("DELETE FROM signins WHERE at < ?").bind(now() - KEPT);
}

/** How it went for this phone. */
export async function result(env, keyHash) {
	const visit = await env.DB.prepare("SELECT result, at FROM signins WHERE key_hash = ?").bind(keyHash).first();
	if (!visit) return "none";
	const isOpen = ["waiting", "busy"].includes(visit.result);
	return isOpen ? (visit.at < now() - LASTS ? "failed" : "waiting") : visit.result;
}

/** The pages in the browser. */
export async function browse(request, env) {
	const url = new URL(request.url);
	const what = `${request.method} ${url.pathname}`;
	if (!hasGoogle(env)) return page(503, "Not yet", "Signing in with Google doesn't work yet.");
	if (what === "GET /google/go") {
		const visit = await find(env, url.searchParams.get("s"));
		if (!visit) return tooLate();
		return page(200, visit.word, "Does your game show these two words too?", `<form method="post"><button>Yes, go to Google</button></form>`
			+ "<p>No? Then close this page. Somebody else may have sent you here.</p>");
	}
	if (what === "POST /google/go") {
		if (request.headers.get("Origin") !== url.origin) return tooLate(); // only from the page above
		const visit = await find(env, url.searchParams.get("s"));
		if (!visit) return tooLate();
		const challenge = new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(visit.verifier)));
		const there = new URL(env.GOOGLE_PAGE ?? "https://accounts.google.com/o/oauth2/v2/auth");
		there.search = new URLSearchParams({
			client_id: env.GOOGLE_CLIENT_ID, redirect_uri: `${url.origin}/google/back`, response_type: "code", scope: "openid",
			state: visit.state, code_challenge: base64url(challenge), code_challenge_method: "S256", prompt: "select_account",
		});
		return new Response(null, {status: 303, headers: {
			...PAGE_HEADERS, Location: there.href, "Set-Cookie": `${COOKIE}=${visit.state}; Path=/; Max-Age=${LASTS}; Secure; HttpOnly; SameSite=Lax`,
		}});
	}
	if (what === "GET /google/back") return comeBack(env, url, request.headers.get("Cookie") ?? "");
	return page(404, "Nothing here", "This page doesn't exist.");
}

async function comeBack(env, url, cookies) {
	const state = url.searchParams.get("state") ?? "";
	if (!STATE.test(state) || !cookies.split("; ").includes(`${COOKIE}=${state}`)) return tooLate();
	// Only once, also when the page is loaded again.
	const visit = await env.DB.prepare("UPDATE signins SET result = 'busy' WHERE state = ? AND result = 'waiting' AND at >= ? RETURNING *")
		.bind(state, now() - LASTS).first();
	if (!visit) return tooLate();
	let result = "failed";
	try {
		const google = url.searchParams.has("code") ? await askGoogle(env, url, visit.verifier) : null; // or they said no
		if (google) result = await join(env, visit.key_hash, google);
	} catch (problem) {
		console.error(problem);
	}
	if (result !== "new") await env.DB.prepare("UPDATE signins SET result = ? WHERE state = ?").bind(result, state).run();
	if (result === "failed") return page(200, "That didn't work", "Nothing has changed. Go back to the game and try again.");
	if (result === "other") return page(200, "Another account", "Your game already belongs to another Google account. Nothing has changed.");
	return page(200, "Done!", "You can close this page and go back to the game.");
}

/** The number of the account, or null. It comes from Google itself, so its signature needs no check. */
async function askGoogle(env, url, verifier) {
	const reply = await fetch(env.GOOGLE_TOKEN ?? "https://oauth2.googleapis.com/token", {method: "POST", body: new URLSearchParams({
		code: url.searchParams.get("code"), client_id: env.GOOGLE_CLIENT_ID, client_secret: env.GOOGLE_CLIENT_SECRET,
		redirect_uri: `${url.origin}/google/back`, grant_type: "authorization_code", code_verifier: verifier,
	})});
	const sent = await reply.json();
	if (!reply.ok || typeof sent.id_token !== "string") {
		console.error("Google says", reply.status, sent.error);
		return null;
	}
	const about = JSON.parse(atob(sent.id_token.split(".")[1].replaceAll("-", "+").replaceAll("_", "/")));
	const isRight = ["https://accounts.google.com", "accounts.google.com"].includes(about.iss) && about.aud === env.GOOGLE_CLIENT_ID
		&& about.exp > now() && typeof about.sub === "string" && /^[!-~]{1,255}$/.test(about.sub);
	return isRight ? about.sub : null;
}

/** This phone belongs to that Google account from now on. */
async function join(env, keyHash, google) {
	const mine = await env.DB.prepare(
		"SELECT id, google FROM players WHERE key_hash = ?1 OR id = (SELECT player_id FROM phones WHERE key_hash = ?1)").bind(keyHash).first();
	if (mine?.google) return mine.google === google ? "done" : "other";
	const known = await env.DB.prepare("SELECT id FROM players WHERE google = ?").bind(google).first();
	if (!known && !mine) { // they get it with their name, see rename() in index.js
		await env.DB.prepare("UPDATE signins SET result = 'new', google = ? WHERE key_hash = ?").bind(google, keyHash).run();
		return "new";
	}
	if (!known) {
		await env.DB.prepare("UPDATE players SET google = ? WHERE id = ?").bind(google, mine.id).run();
		return "done";
	}
	const steps = [env.DB.prepare("INSERT OR REPLACE INTO phones (key_hash, player_id) VALUES (?, ?)").bind(keyHash, known.id)];
	if (mine) { // two players become one, with the best of both
		steps.push(
			env.DB.prepare("INSERT INTO scores (list, period, player_id, points, look, at) "
				+ "SELECT list, period, ?1, points, look, at FROM scores WHERE player_id = ?2 "
				+ "ON CONFLICT (list, period, player_id) DO UPDATE SET points = excluded.points, look = excluded.look, at = excluded.at "
				+ "WHERE excluded.points > scores.points").bind(known.id, mine.id),
			...move(env, mine.id, known.id),
			...moveGifts(env, mine.id, known.id),
			...forget(env, mine.id));
	}
	await env.DB.batch(steps);
	return "done";
}

/** What has to happen to forget a player. */
export function forget(env, id) {
	return [
		"DELETE FROM scores WHERE player_id = ?",
		"DELETE FROM prizes WHERE player_id = ?",
		"DELETE FROM gifts WHERE to_id = ?",
		"DELETE FROM gifts WHERE from_id = ?",
		"DELETE FROM friends WHERE friend_id = ?1 AND player_id IN (SELECT friend_id FROM friends WHERE player_id = ?1)",
		"DELETE FROM friends WHERE player_id = ?",
		"DELETE FROM asked WHERE to_id = ?",
		"DELETE FROM asked WHERE from_id = ?",
		"DELETE FROM reports WHERE player_id = ?",
		"DELETE FROM reports WHERE by_id = ?",
		"DELETE FROM visits WHERE player_id = ?",
		"DELETE FROM signins WHERE result = 'done' AND key_hash IN (SELECT key_hash FROM phones WHERE player_id = ?1 "
			+ "UNION SELECT key_hash FROM players WHERE id = ?1)",
		"DELETE FROM phones WHERE player_id = ?",
		"DELETE FROM players WHERE id = ?",
	].map((step) => env.DB.prepare(step).bind(id));
}

async function find(env, state) {
	if (!STATE.test(state ?? "")) return null;
	return env.DB.prepare("SELECT * FROM signins WHERE state = ? AND result = 'waiting' AND at >= ?").bind(state, now() - LASTS).first();
}

const PAGE_HEADERS = {
	"Cache-Control": "no-store",
	"Referrer-Policy": "same-origin", // the address has a secret in it
	"X-Content-Type-Options": "nosniff",
	"X-Frame-Options": "DENY",
};

const tooLate = () => page(400, "Too late", "This page doesn't work any more. Go back to the game and try again.");

function page(status, title, text, more = "") {
	return new Response(`<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<meta name="robots" content="noindex"><title>Knoflook Nights</title><style>
body{margin:0;min-height:100vh;display:grid;place-content:center;justify-items:center;text-align:center;padding:24px;box-sizing:border-box;
background:#15182b;color:#c8d3e0;font:20px/1.5 system-ui,sans-serif}
h1{color:#ffd64a;font-size:40px;margin:8px 0}small{color:#8f9bb3}p{max-width:22em;margin:8px 0}
button{margin:24px 0;padding:16px 28px;font:inherit;font-weight:bold;color:#fff;background:#4d3d1a;border:3px solid #ffd64a;border-radius:8px}
</style><small>Knoflook Nights</small><h1>${title}</h1><p>${text}</p>${more}</html>`,
	{status, headers: {...PAGE_HEADERS, "Content-Type": "text/html; charset=utf-8",
		"Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; frame-ancestors 'none'"}});
}
