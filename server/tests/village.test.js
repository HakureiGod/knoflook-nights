// The village, on the whole server.
import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import {after, before, test} from "node:test";
import {LocalServer} from "./local_server.js";

const ROOM = 16;
const server = new LocalServer(8807);
const key = (number) => String(number + 700).padStart(64, "0");
const hash = (number) => createHash("sha256").update(key(number)).digest("hex");
const wait = (time) => new Promise((done) => setTimeout(done, time));

/** A phone in the village. */
class Phone {
	heard = [];
	constructor(number, look = "nora/crown/") {
		this.line = new WebSocket(`ws://127.0.0.1:8807/village?look=${look}`, ["knoflook", `key.${key(number)}`]);
		this.line.onmessage = ({data}) => this.heard.push(data === "pong" ? data : JSON.parse(data));
		this.line.onclose = ({code}) => { this.closed = code; };
		this.line.onerror = () => { this.closed ??= 1006; }; // all that Node 22.23 says when the server refuses
	}

	async next(what = () => true) {
		for (let tries = 0; tries < 200; tries++) {
			const found = this.heard.findIndex(what);
			if (found >= 0) return this.heard.splice(0, found + 1).at(-1);
			if (this.closed) return null;
			await wait(20);
		}
		return undefined;
	}

	say(...words) {
		this.line.send(JSON.stringify(words));
	}

	async leave() {
		this.line.close();
		await wait(150);
	}
}

before(async () => {
	const sql = [];
	for (let number = 1; number <= 20; number++) sql.push(`INSERT INTO players (id, key_hash, name, joined) VALUES ('p${number}', '${hash(number)}', '${number === 2 ? "Señor Ajo" : "Clove " + number}', 1);`);
	sql.push("INSERT INTO friends VALUES ('p18', 'p19'), ('p19', 'p18'); UPDATE players SET is_hidden = 1 WHERE id = 'p3';");
	await server.start(sql.join(""));
});

after(() => server.stop());

test("only with a name, and with a look", async () => {
	assert.equal((await server.ask("GET", undefined, key(1), "/village"))[0], 401, "the key comes another way");
	assert.equal(await new Phone(99).next(), null, "nobody");
	assert.equal(await new Phone(1, "<b>").next(), null, "a strange look");
});

test("two players see each other", async () => {
	const one = new Phone(1);
	assert.deepEqual(await one.next(), {you: 1, all: []});
	assert.equal(one.line.protocol, "knoflook");
	one.say(0, 3.456, -2);
	await wait(100);
	const two = new Phone(2, "garlic_kid//");
	assert.deepEqual(await two.next(), {you: 2, all: [{n: 1, id: "p1", name: "Clove 1", look: "nora/crown/", medal: 0, x: 3.46, y: -2}]});
	assert.deepEqual(await one.next(), {in: {n: 2, id: "p2", name: "Señor Ajo", look: "garlic_kid//", medal: 0, x: 0.5, y: 0.5}});
	two.say(0, 1, 2);
	assert.deepEqual(await one.next(), [0, 2, 1, 2]);
	two.say(1, 7);
	two.say(1, 3); // too soon after the first
	for (const nonsense of [[0, 1], [0, "1", 2], [0, 1000, 2], [1, 8], [1, 1.5], [2, "hello"], {in: 5}, "hello"]) two.line.send(JSON.stringify(nonsense));
	two.line.send("no json");
	two.say(0, 5, 5);
	assert.deepEqual(await one.next(), [1, 2, 7]);
	assert.deepEqual(await one.next(), [0, 2, 5, 5], "nothing in between");
	assert.equal(two.heard.length, 0, "you don't hear yourself");
	two.line.send("ping");
	assert.equal(await two.next(), "pong");

	const friends = async (number, id) => (await server.ask("POST", {id}, key(number), "/me/friends"))[1].result;
	assert.equal(await friends(1, "p2"), "asked", "without a code");
	assert.equal(await friends(1, "p5"), "left", "but only who is here");
	await two.leave();
	assert.deepEqual(await one.next(), {out: 2});
	assert.equal(await friends(1, "p2"), "left");

	const again = new Phone(1);
	assert.deepEqual(await again.next(), {you: 1, all: []}, "never there twice");
	assert.equal(await one.next(), null);
	assert.equal(one.closed, 4001);
	const three = new Phone(3);
	assert.equal((await three.next()).you, 2);
	assert.equal((await again.next()).in.name, "Secret Garlic");
	for (let number = 0; number < 120; number++) three.say(0, number / 9, 0);
	assert.deepEqual(await again.next((one) => one.out), {out: 2}, "too much");
	await wait(100);
	assert.equal(three.closed, 4008);
	await again.leave();
});

test("full, and friends come together", async () => {
	const phones = [];
	for (let number = 1; number <= ROOM; number++) {
		phones.push(new Phone(number));
		assert.equal((await phones.at(-1).next()).you, number);
	}
	const alone = new Phone(18);
	assert.deepEqual(await alone.next(), {you: 1, all: []}, "in the next village");
	await phones[4].leave();
	const other = new Phone(17);
	const hello = await other.next();
	assert.equal(hello.you, 5, "the place that came free");
	assert.equal(hello.all.length, ROOM - 1);
	await phones[0].leave();
	const friend = new Phone(19);
	assert.deepEqual((await friend.next()).all.map((one) => one.id), ["p18"], "with a friend, though the first one has room");
	await server.ask("DELETE", undefined, key(19));
	await alone.leave();
	await friend.leave();
	for (const phone of phones) phone.line.close();
	other.line.close();
});
