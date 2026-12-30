// The daily gifts between friends, on the whole server.
import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import {after, before, test} from "node:test";
import {today} from "../src/lists.js";
import {LocalServer} from "./local_server.js";

const server = new LocalServer(8806);
const key = (number) => String(number + 700).padStart(64, "0");
const hash = (number) => createHash("sha256").update(key(number)).digest("hex");
const day = today();
const look = async (number) => (await server.ask("GET", undefined, key(number), "/me/friends"))[1];
const give = async (number, id) => (await server.ask("POST", {id}, key(number), "/me/gifts"))[1];
const from = (gifts) => gifts.map((one) => [one.day, one.name, one.petals]);

before(async () => {
	// Everybody is a friend of Clove 1, and 2 also of 3. Phone 50 belongs to 1 too.
	const sql = [`INSERT INTO phones VALUES ('${hash(50)}', 'p1');`, "INSERT INTO friends VALUES ('p2', 'p3'), ('p3', 'p2');"];
	for (let number = 1; number <= 9; number++) {
		sql.push(`INSERT INTO players (id, key_hash, name, joined, look) VALUES ('p${number}', '${hash(number)}', 'Clove ${number}', 1, 'nora//');`);
		if (number > 1) sql.push(`INSERT INTO friends VALUES ('p1', 'p${number}'), ('p${number}', 'p1');`);
	}
	sql.push(`INSERT INTO gifts (to_id, day, from_id) VALUES ('p9', ${day - 3}, 'p1'), ('p9', ${day - 14}, 'p1'), ('p9', ${day - 13}, 'p1');`);
	await server.start(sql.join(""));
});

after(() => server.stop());

test("one a day, for one phone", async () => {
	const done = await give(2, "p1");
	assert.equal(done.result, "given");
	assert.deepEqual(done.friends.map((one) => [one.id, one.given]), [["p1", true], ["p3", false]]);
	assert.equal((await give(2, "p1")).result, "already");
	assert.deepEqual((await look(1)).gifts, [{id: "p2", name: "Clove 2", look: "nora//", day, petals: 1}]);
	assert.equal((await look(1)).gifts.length, 1, "again, when the answer got lost");
	assert.deepEqual((await look(50)).gifts, [], "not on their other phone too");
	assert.deepEqual((await look(2)).gifts, [], "nothing for who gave it");
	assert.equal((await give(3, "p4")).result, "gone", "only to friends");
	assert.equal((await give(3, "p3")).result, "gone", "not to yourself");
	assert.equal((await server.ask("POST", {}, key(3), "/me/gifts"))[0], 422);
	await server.ask("DELETE", {id: "p2"}, key(1), "/me/friends");
	await server.ask("POST", {code: (await look(1)).code}, key(2), "/me/friends");
	await server.ask("PUT", {id: "p2", yes: true}, key(1), "/me/friends");
	assert.equal((await give(2, "p1")).result, "already", "also when they were gone for a moment");
});

test("not more than five a day, and all at once", async () => {
	const results = [];
	for (const number of [3, 4, 5, 6, 7]) results.push((await give(number, "p1")).result);
	assert.deepEqual(results, ["given", "given", "given", "given", "they_full"]);
	const all = await give(1, "all");
	assert.deepEqual([all.result, all.friends.every((one) => one.given)], ["given", true]);
	assert.equal((await give(1, "all")).result, "already");
	assert.equal((await give(3, "all")).result, "given", "to who can still get one");
	assert.deepEqual(from((await look(2)).gifts), [[day, "Clove 1", 1], [day, "Clove 3", 1]]);
	assert.equal((await give(7, "all")).result, "they_full");
});

test("they wait, but not for ever", async () => {
	assert.deepEqual(from((await look(9)).gifts), [[day - 13, "Clove 1", 1], [day - 3, "Clove 1", 1], [day, "Clove 1", 1]]);
	await server.ask("DELETE", undefined, key(1));
	assert.deepEqual((await look(9)).gifts, [], "gone with the player");
});
