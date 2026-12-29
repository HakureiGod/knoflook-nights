// The whole server, with a real (empty) database on this computer.
import assert from "node:assert/strict";
import {spawn, spawnSync} from "node:child_process";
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

async function ask(method, body, key = KEY) {
	const headers = key ? {Authorization: `Bearer ${key}`} : {};
	const reply = await fetch(`${HOME}/me`, {method, headers, body: typeof body === "object" ? JSON.stringify(body) : body});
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

test("not a crowd of new players from one address", async () => {
	const seen = [];
	for (let number = 10; number < 24; number++) seen.push((await ask("PUT", {name: "Clove"}, String(number).repeat(32)))[0]);
	assert.ok(seen.includes(200) && seen.includes(429), seen.join());
});
