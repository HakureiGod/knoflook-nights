// The village: up to 16 players walk around together and see each other. They can wave, but nobody can write anything.
//
// Every village is one Durable Object with a line (WebSocket) to each player. It only passes on what they do, and sleeps
// when nobody does anything: a village where people stand still costs nothing. Over the free limit of a day Cloudflare
// answers with an error, and the game says that the village sleeps.
//
//   GET /village?look=garlic_kid//   opens a line. Browsers can't send a header along with that, so the key is the second
//                                    word of Sec-WebSocket-Protocol: "knoflook, key.<key>"
//
// From a phone:   [0, x, y] I walked there    [1, emote] 0 to 7    [2] a log on the fire
//                 [3, x, y, right, down] I kicked the ball from there, so fast    "ping", and "pong" comes back
// To a phone:     {"you": number, "all": [player], "fire": heat, "ball": [x, y, right, down, ms ago] or null}  who is here, and the first thing you hear
//                 {"in": player}   {"out": number}   [0, number, x, y]   [1, number, emote]   [2, number, heat]
//                 [3, number, x, y, right, down]  every phone works out itself how it rolls on
// A player is {n, id, name, look, medal, x, y}; n is their number in this village.

import {DurableObject} from "cloudflare:workers";
import {HOTTEST, cooled} from "./fire.js";
import {HERE_TOO_LONG} from "./friends.js";

export const ROOM = 16; // players
export const VILLAGES = 8;
export const WORDS = "knoflook";
const LOOK = /^[a-z0-9_]{1,30}\/[a-z0-9_]{0,24}\/[a-z0-9_]{0,24}$/;
const EMOTES = 8;
const FAR = 40; // metres; the village ends long before
const START = [0.5, 0.5];
const MOST = 50; // messages in so many seconds: after a hiccup a few come at once
const SECONDS = 5;
const EMOTE_EVERY = 700; // milliseconds
const LOG_EVERY = 2500;
const KICK_EVERY = 200;
const FASTEST = 12; // metres a second, of the ball
const BALL_KEPT = 60_000; // after that it lies in its own place again
const LOST = 70_000; // without a ping for so long, they are gone
const SWEEP = 20_000;
export const CODES = {twice: 4001, tooMuch: 4008, lost: 4009};

export const readLook = (text) => typeof text === "string" && LOOK.test(text) ? text : null;

/** The key in what came along with the question, or "". */
export const readKey = (header) => (header ?? "").split(",").map((one) => one.trim()).find((one) => one.startsWith("key."))?.slice(4) ?? "";

const now = () => Math.floor(Date.now() / 1000);
const refuse = (status, error) => Response.json({error}, {status});

/** Opens a line to the village where friends are, or else the first one with room. */
export async function visit(request, env, me, medal) {
	const look = readLook(new URL(request.url).searchParams.get("look"));
	if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket" || !look) return refuse(400, "visit");
	const {results} = await env.DB.prepare("SELECT v.player_id, v.village FROM friends f CROSS JOIN visits v ON v.player_id = f.friend_id "
		+ "WHERE f.player_id = ? AND v.at > ? ORDER BY v.at DESC").bind(me.id, now() - HERE_TOO_LONG).all();
	const tries = [...new Set(results.map((one) => one.village))].map((village) =>
		({village, friends: results.filter((one) => one.village === village).map((one) => one.player_id)}));
	for (let village = 1; village <= VILLAGES; village++) tries.push({village, friends: []});
	for (const {village, friends} of tries) {
		const asked = new Request(request);
		asked.headers.set("X-Player", encodeURIComponent(JSON.stringify({id: me.id, name: me.name, look, medal, village, friends})));
		const reply = await env.VILLAGES.get(env.VILLAGES.idFromName(`village ${village}`)).fetch(asked);
		if (reply.status !== 409) return reply;
	}
	return refuse(503, "full");
}

export class Village extends DurableObject {
	#busy = new Map(); // of every line: what it said these seconds. Forgetting it now and then is fine
	#swept = 0;
	// Both are kept with the lines, so they are still there after a sleep and cost nothing.
	#fire = null; // {heat, at}
	#ball = null; // {kick: [x, y, right, down], at}

	constructor(ctx, env) {
		super(ctx, env);
		ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair("ping", "pong"));
		for (const [, one] of this.#lines()) {
			if (one.fire && !(this.#fire?.at > one.fire.at)) this.#fire = one.fire;
			if (one.ball && !(this.#ball?.at > one.ball.at)) this.#ball = one.ball;
		}
	}

	async fetch(request) {
		const {village, friends, ...me} = JSON.parse(decodeURIComponent(request.headers.get("X-Player")));
		this.#sweep();
		for (const [line, one] of this.#lines()) {
			if (one.id === me.id) this.#leave(line, CODES.twice, false); // on another phone, or the line broke
		}
		const here = this.#lines();
		if (here.length >= ROOM || (friends.length > 0 && !here.some(([, one]) => friends.includes(one.id)))) return refuse(409, "full");
		const taken = new Set(here.map(([, one]) => one.n));
		let n = 1;
		while (taken.has(n)) n++;
		const player = {n, ...me, x: START[0], y: START[1]};
		const [theirs, ours] = Object.values(new WebSocketPair());
		this.ctx.acceptWebSocket(ours);
		ours.serializeAttachment({...player, since: Date.now(), fire: this.#fire, ball: this.#ball});
		const since = Date.now() - (this.#ball?.at ?? 0);
		ours.send(JSON.stringify({you: n, all: here.map(([, {since: _, fire, ball, emoted, logged, kicked, ...one}]) => one), fire: this.#heat(),
			ball: since < BALL_KEPT ? [...this.#ball.kick, since] : null}));
		this.#tell({in: player}, ours);
		await this.env.DB.prepare("INSERT INTO visits (player_id, village, at) VALUES (?1, ?2, ?3) ON CONFLICT (player_id) DO UPDATE "
			+ "SET village = excluded.village, at = excluded.at").bind(me.id, village, now()).run();
		return new Response(null, {status: 101, webSocket: theirs, headers: {"Sec-WebSocket-Protocol": WORDS}});
	}

	webSocketMessage(line, text) {
		const me = line.deserializeAttachment();
		if (!me || me.gone) return;
		if (this.#isTooMuch(line)) return this.#leave(line, CODES.tooMuch);
		let said = null;
		try {
			said = typeof text === "string" && text.length < 80 ? JSON.parse(text) : null;
		} catch { /* not one of ours */ }
		if (!Array.isArray(said)) return;
		if (said[0] === 0 && said.length === 3 && said.slice(1).every((one) => Number.isFinite(one) && Math.abs(one) <= FAR)) {
			[me.x, me.y] = said.slice(1).map((one) => Math.round(one * 100) / 100);
			line.serializeAttachment(me);
			this.#tell([0, me.n, me.x, me.y], line);
		} else if (said[0] === 1 && Number.isInteger(said[1]) && said[1] >= 0 && said[1] < EMOTES && Date.now() - (me.emoted ?? 0) >= EMOTE_EVERY) {
			me.emoted = Date.now();
			line.serializeAttachment(me);
			this.#tell([1, me.n, said[1]], line);
		} else if (said[0] === 2 && said.length === 1 && Date.now() - (me.logged ?? 0) >= LOG_EVERY) {
			me.logged = Date.now();
			this.#fire = {heat: Math.min(HOTTEST, cooled(this.#fire, Date.now()) + 1), at: Date.now()};
			line.serializeAttachment({...me, fire: this.#fire});
			this.#tell([2, me.n, this.#heat()], null); // also to whoever threw it
		} else if (said[0] === 3 && said.length === 5 && said.slice(1).every((one) => Number.isFinite(one)) && said.slice(1, 3).every((one) => Math.abs(one) <= FAR)
				&& Math.hypot(said[3], said[4]) <= FASTEST && Date.now() - (me.kicked ?? 0) >= KICK_EVERY) {
			me.kicked = Date.now();
			this.#ball = {kick: said.slice(1), at: me.kicked};
			line.serializeAttachment({...me, ball: this.#ball});
			this.#tell([3, me.n, ...this.#ball.kick], null); // to everybody in the same order, so the last kick is the same for all
		}
		if (Date.now() - this.#swept > SWEEP) this.#sweep();
	}

	async webSocketClose(line, code) {
		await this.#forget(line);
		try {
			line.close(code === 1005 || code === 1006 ? 1000 : code);
		} catch { /* closed already */ }
	}

	webSocketError(line) {
		return this.#forget(line);
	}

	#heat() {
		return Math.round(cooled(this.#fire, Date.now()) * 10) / 10;
	}

	/** Everybody who is here: [line, player]. */
	#lines() {
		return this.ctx.getWebSockets().map((line) => [line, line.deserializeAttachment()])
			.filter(([line, one]) => one && !one.gone && line.readyState === WebSocket.OPEN);
	}

	#tell(what, but) {
		const text = JSON.stringify(what);
		for (const [line] of this.#lines()) {
			if (line === but) continue;
			try {
				line.send(text);
			} catch { /* it is just closing */ }
		}
	}

	#isTooMuch(line) {
		const part = Math.floor(Date.now() / 1000 / SECONDS);
		const busy = this.#busy.get(line);
		const many = busy?.part === part ? busy.many + 1 : 1;
		this.#busy.set(line, {part, many});
		return many > MOST;
	}

	/** Phones that lost their internet never say goodbye. */
	#sweep() {
		this.#swept = Date.now();
		for (const [line, one] of this.#lines()) {
			const heard = this.ctx.getWebSocketAutoResponseTimestamp(line)?.getTime() ?? one.since;
			if (Date.now() - heard > LOST) this.#leave(line, CODES.lost);
		}
	}

	#leave(line, code, forgets = true) {
		const gone = this.#forget(line, forgets);
		if (forgets) this.ctx.waitUntil(gone);
		line.close(code, "");
	}

	/** Once for every line. */
	async #forget(line, isAway = true) {
		const me = line.deserializeAttachment();
		this.#busy.delete(line);
		if (!me || me.gone) return;
		line.serializeAttachment({...me, gone: true});
		this.#tell({out: me.n}, line);
		const [heir] = this.#lines(); // the fire burns on, and the ball rolls on
		if (heir) heir[0].serializeAttachment({...heir[1], fire: this.#fire, ball: this.#ball});
		if (isAway) await this.env.DB.prepare("DELETE FROM visits WHERE player_id = ?").bind(me.id).run();
	}
}
