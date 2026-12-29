// The whole server, with a real (empty) database on this computer.
import assert from "node:assert/strict";
import {spawn, spawnSync} from "node:child_process";
import {createHash} from "node:crypto";
import {mkdtempSync, rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {after, before, test} from "node:test";

const PORT = 8799;
const HOME = `http://127.0.0.1:${PORT}`;
const KEY = "a1".repeat(32);
const folder = mkdtempSync(join(tmpdir(), "nights-server-"));
const wrangler = join(import.meta.dirname, "../node_modules/.bin/wrangler");
const options = {cwd: join(import.meta.dirname, ".."), env: {...process.env, WRANGLER_SEND_METRICS: "false", CI: "1"}};
let server;

before(async () => {
	const made = spawnSync(wrangler, ["d1", "migrations", "apply", "DB", "--local", "--persist-to", folder], options);
	assert.equal(made.status, 0, String(made.stderr));
	// A crowd in a list of its own: Extra 1 is the best, and Extra 60, with the key "f...", the last.
	const last = createHash("sha256").update("f".repeat(64)).digest("hex");
	const crowd = Array.from({length: 60}, (_, number) => number + 1).map((number) =>
		`INSERT INTO players (id, key_hash, name, joined) VALUES ('x${number}', '${number === 60 ? last : number}', 'Extra ${number}', 1);`
		+ `INSERT INTO scores VALUES ('daily.9', 20000, 'x${number}', ${number > 58 ? 100 : 1000 - number}, 'nora//', ${number});`);
	const filled = spawnSync(wrangler, ["d1", "execute", "DB", "--local", "--persist-to", folder, "--command", crowd.join("")], options);
	assert.equal(filled.status, 0, String(filled.stderr));
	server = spawn(wrangler, ["dev", "--local", "--port", PORT, "--persist-to", folder], {...options, detached: true, stdio: "ignore"});
	for (let tries = 0; tries < 100; tries++) {
		if (await fetch(HOME).then((r) => r.ok, () => false)) return;
		await new Promise((done) => setTimeout(done, 300));
	}
	throw new Error("the server didn't start");
});

after(() => {
	process.kill(-server.pid);
	rmSync(folder, {recursive: true, force: true});
});

async function ask(method, body, key = KEY, path = "/me") {
	const headers = key ? {Authorization: `Bearer ${key}`} : {};
	const reply = await fetch(HOME + path, {method, headers, body: typeof body === "object" ? JSON.stringify(body) : body});
	return [reply.status, await reply.json()];
}

test("a player comes, changes their name and leaves", async () => {
	assert.equal((await ask("GET"))[0], 404);
	const [status, player] = await ask("PUT", {name: "  Sir  Clove "});
	assert.equal(status, 200);
	assert.equal(player.name, "Sir Clove");
	const [, same] = await ask("PUT", {name: "Nora"});
	assert.deepEqual(same, {id: player.id, name: "Nora"}, "the same player");
	assert.deepEqual(await ask("GET"), [200, same]);
	assert.equal((await ask("DELETE"))[0], 200);
	assert.equal((await ask("DELETE"))[0], 200, "twice is fine");
	assert.equal((await ask("GET"))[0], 404);
});

test("what isn't allowed", async () => {
	assert.deepEqual(await ask("PUT", {name: "fuck"}), [422, {error: "name"}]);
	assert.equal((await ask("PUT", "{nonsense"))[0], 400);
	assert.equal((await ask("PUT", "null"))[0], 422);
	assert.equal((await ask("PUT", "x".repeat(2000)))[0], 413);
	assert.equal((await ask("PUT", {name: "Nora"}, ""))[0], 401);
	assert.equal((await ask("PUT", {name: "Nora"}, "short"))[0], 401);
	assert.equal((await ask("POST", {}))[0], 405);
	assert.equal((await fetch(`${HOME}/else`)).status, 404);
});

test("the web page may ask", async () => {
	const reply = await fetch(`${HOME}/me`, {method: "OPTIONS"});
	assert.equal(reply.status, 204);
	assert.match(reply.headers.get("Access-Control-Allow-Headers"), /Authorization/);
});

test("the lists", async () => {
	const day = Math.floor(Date.now() / 86_400_000);
	const keys = ["b", "c", "d", "e"].map((one) => one.repeat(64));
	const ids = [];
	for (const [number, key] of keys.entries()) ids.push((await ask("PUT", {name: `Clove ${number}`}, key))[1].id);
	const send = async (number, list, points, when = day) =>
		(await ask("PUT", {list, day: when, points, look: "garlic_kid/crown/"}, keys[number], "/me/scores"))[0];
	const look = async (number, path) => (await ask("GET", undefined, number < 0 ? "" : keys[number], `/lists/${path}`))[1];

	assert.equal(await send(0, "rush.1", 300_000 - 200), 200, "three bosses in 200 seconds");
	assert.equal(await send(1, "rush.1", 500_000 - 400), 200, "five in 400");
	assert.equal(await send(2, "rush.1", 500_000 - 300, 0), 200, "from before the lists: only for all time");
	assert.equal(await send(1, "rush.1", 500_000 - 450), 200, "a worse one changes nothing");
	const all = await look(0, "rush.1/all");
	assert.deepEqual(all.best.map((one) => [one.place, one.name, one.points]),
		[[1, "Clove 2", 499_700], [2, "Clove 1", 499_600], [3, "Clove 0", 299_800]]);
	assert.equal(all.you.place, 3);
	assert.deepEqual((await look(0, "rush.1/week")).best.map((one) => one.name), ["Clove 1", "Clove 0"]);
	assert.deepEqual((await look(0, "rush.2/all")).best, [], "other rules, another list");
	assert.equal((await look(-1, "rush.1/all")).you, null, "looking without a name");

	assert.equal(await send(0, "daily.1", 700), 200);
	assert.equal(await send(1, "daily.1", 700, day - 1), 200, "yesterday, sent late");
	assert.deepEqual((await look(1, `daily.1/${day}`)).best.map((one) => one.name), ["Clove 0"]);
	assert.equal((await look(1, `daily.1/${day}`)).you, null);

	for (const [list, points, when] of [["daily.1", 0], ["daily.1", 99_999], ["daily.1", 1.5], ["daily.1", 700, day - 30], ["daily.1", 700, day + 5],
		["daily.1", 700, 0], ["rush.1", 500_000 - 3], ["other.1", 5], ["rush", 5], [null, 5], ["constructor.1", 5]]) {
		assert.equal(await send(0, list, points, when), 422, `${list} ${points} ${when}`);
	}
	assert.equal((await ask("GET", undefined, KEY, "/lists/rush.1/ever"))[0], 404);

	const report = (number, id) => ask("POST", {id}, keys[number], "/reports");
	assert.equal((await report(1, ids[1]))[0], 422, "not yourself");
	for (const number of [0, 2, 2]) await report(number, ids[1]);
	assert.equal((await look(0, "rush.1/all")).best[1].name, "Clove 1", "two people aren't enough");
	await report(3, ids[1]);
	assert.equal((await look(0, "rush.1/all")).best[1].name, "Secret Garlic");
	assert.equal((await look(1, "rush.1/all")).needs_name, true);
	assert.equal((await ask("PUT", {name: "Clove 1"}, keys[1]))[0], 422, "not the same name again");
	assert.equal((await ask("PUT", {name: "Better"}, keys[1]))[0], 200);
	assert.equal((await look(1, "rush.1/all")).you.name, "Better");

	await ask("DELETE", undefined, keys[1]);
	assert.deepEqual((await look(0, "rush.1/all")).best.map((one) => one.name), ["Clove 2", "Clove 0"], "gone with their scores");
});

test("your own place below the best fifty", async () => {
	const [, list] = await ask("GET", undefined, "f".repeat(64), "/lists/daily.9/20000");
	assert.equal(list.best.length, 50);
	assert.equal(list.best[49].name, "Extra 50");
	assert.deepEqual(list.you, {place: 60, id: "x60", name: "Extra 60", points: 100, look: "nora//"}, "after the one who was first");
});

test("not a crowd of new players from one address", async () => {
	const seen = [];
	for (let number = 10; number < 24; number++) seen.push((await ask("PUT", {name: "Clove"}, String(number).repeat(32)))[0]);
	assert.ok(seen.includes(200) && seen.includes(429), seen.join());
});
