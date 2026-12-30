// Friends, on the whole server.
import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import {after, before, test} from "node:test";
import {MOST, readCode} from "../src/friends.js";
import {today} from "../src/lists.js";
import {LocalServer} from "./local_server.js";

const server = new LocalServer(8805);
const key = (number) => String(number + 500).padStart(64, "0");
const hash = (number) => createHash("sha256").update(key(number)).digest("hex");
const friends = async (number, method = "GET", body = undefined) => (await server.ask(method, body, key(number), "/me/friends"))[1];
const names = (list) => list.map((one) => one.name);

before(async () => {
	const sql = [];
	for (let number = 1; number <= 8; number++) sql.push(`INSERT INTO players (id, key_hash, name, joined) VALUES ('p${number}', '${hash(number)}', 'Clove ${number}', 1);`);
	for (let number = 0; number < MOST; number++) sql.push(`INSERT INTO players (id, key_hash, name, joined) VALUES ('x${number}', 'x${number}', 'Extra', 1); INSERT INTO friends VALUES ('p8', 'x${number}'), ('x${number}', 'p8');`);
	await server.start(sql.join(""));
});

after(() => server.stop());

test("a code", () => {
	assert.equal(readCode(" k7m-4qx"), "K7M4QX");
	for (const wrong of ["K7M4Q", "K7M4QXX", "K7M4QO", "", null, 5, "K7M4QX".repeat(9)]) assert.equal(readCode(wrong), null);
});

test("asking, yes, and the list of friends", async () => {
	const {code, friends: none} = await friends(1);
	assert.equal(readCode(code), code);
	assert.equal((await friends(1)).code, code, "always the same");
	assert.deepEqual(none, []);
	assert.equal((await friends(2, "POST", {code: "222222"})).result, "code");
	assert.equal((await friends(1, "POST", {code})).result, "self");
	const asked = await friends(2, "POST", {code: code.toLowerCase()});
	assert.deepEqual([asked.result, names(asked.waiting), asked.friends], ["asked", ["Clove 1"], []]);
	assert.deepEqual(names((await friends(1)).asked), ["Clove 2"]);
	assert.equal((await friends(3, "PUT", {id: "p2", yes: true})).result, "gone", "not for somebody else");

	const score = (number, points) => server.ask("PUT", {list: "mine.1", day: today(), points, look: `nora/crown/${number}`}, key(number), "/me/scores");
	await score(1, 600 * 100_000);
	await score(2, 700 * 100_000);
	await score(3, 800 * 100_000);
	const yes = await friends(1, "PUT", {id: "p2", yes: true});
	assert.equal(yes.result, "friends");
	assert.deepEqual(yes.friends, [{id: "p2", name: "Clove 2", look: "nora/crown/2", medal: 0, given: false, nights: {"mine.1": 70_000_000}}]);
	assert.deepEqual([yes.asked, (await friends(2)).waiting], [[], []]);
	const list = async (number, when) => (await server.ask("GET", undefined, number ? key(number) : "", `/lists/mine.1/${when}/friends`))[1];
	for (const when of ["all", "week"]) {
		const {best, you} = await list(1, when);
		assert.deepEqual(best.map((one) => [one.place, one.name]), [[1, "Clove 2"], [2, "Clove 1"]], "without the third one");
		assert.equal(you.place, 2);
	}
	assert.deepEqual((await list(0, "all")).best, [], "without a name you have no friends");
	assert.equal((await server.ask("GET", undefined, key(1), "/lists/mine.1/all/enemies"))[0], 404);

	assert.equal((await friends(2, "DELETE", {id: "p1"})).result, "removed");
	assert.deepEqual((await friends(1)).friends, [], "for both of them");
});

test("both ask, and a no", async () => {
	const [three, four, five] = [(await friends(3)).code, (await friends(4)).code, (await friends(5)).code];
	await friends(3, "POST", {code: four});
	assert.equal((await friends(4, "POST", {code: three})).result, "friends", "they wanted the same");
	await friends(3, "POST", {code: five});
	assert.equal((await friends(5, "PUT", {id: "p3", yes: false})).result, "refused");
	assert.equal((await friends(3, "POST", {code: five})).result, "asked", "nobody says it was a no");
	assert.deepEqual((await friends(5)).asked, [], "and it doesn't come again");
	await friends(3, "DELETE", {id: "p5"});
	await friends(3, "POST", {code: five});
	assert.deepEqual((await friends(5)).asked, [], "not in this way either");
	assert.equal((await friends(5, "POST", {code: three})).result, "friends", "but they can still change their mind");
	await server.ask("DELETE", undefined, key(3));
	assert.deepEqual([(await friends(4)).friends, (await friends(5)).friends], [[], []], "gone with the player");
});

test("not too many", async () => {
	const {code} = await friends(8);
	assert.equal((await friends(6, "POST", {code})).result, "asked");
	assert.equal((await friends(8, "PUT", {id: "p6", yes: true})).result, "full");
	assert.equal((await friends(8, "POST", {code: (await friends(7)).code})).result, "full");
});
