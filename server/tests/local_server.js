// The whole server, with a real (empty) database on this computer.
import assert from "node:assert/strict";
import {spawn, spawnSync} from "node:child_process";
import {mkdtempSync, rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";

const wrangler = join(import.meta.dirname, "../node_modules/.bin/wrangler");
const options = {cwd: join(import.meta.dirname, ".."), env: {...process.env, WRANGLER_SEND_METRICS: "false", CI: "1"}};

export class LocalServer {
	constructor(port) {
		this.port = port;
		this.home = `http://127.0.0.1:${port}`;
		this.folder = mkdtempSync(join(tmpdir(), "nights-server-"));
	}

	#database(...words) {
		const done = spawnSync(wrangler, ["d1", ...words, "--local", "--persist-to", this.folder], options);
		assert.equal(done.status, 0, String(done.stderr));
	}

	/** sql: what is in the database already. settings: like "NAME:value". */
	async start(sql = "", settings = []) {
		this.#database("migrations", "apply", "DB");
		if (sql) this.#database("execute", "DB", "--command", sql);
		this.running = spawn(wrangler, ["dev", "--local", "--port", this.port, "--inspector-port", this.port + 100, "--persist-to", this.folder,
			...settings.flatMap((one) => ["--var", one])], {...options, detached: true, stdio: "ignore"});
		for (let tries = 0; tries < 100; tries++) {
			if (await fetch(this.home).then((r) => r.ok, () => false)) return;
			await new Promise((done) => setTimeout(done, 300));
		}
		throw new Error("the server didn't start");
	}

	stop() {
		if (this.running) process.kill(-this.running.pid);
		rmSync(this.folder, {recursive: true, force: true});
	}

	async ask(method, body, key, path = "/me") {
		const headers = key ? {Authorization: `Bearer ${key}`} : {};
		const reply = await fetch(this.home + path, {method, headers, body: typeof body === "object" ? JSON.stringify(body) : body});
		return [reply.status, await reply.json()];
	}
}
