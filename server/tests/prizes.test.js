// The prizes of a week. The players and the week that is over are in the database already.
import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import {after, before, test} from "node:test";
import {today, weekOf} from "../src/lists.js";
import {closedWeek} from "../src/prizes.js";
import {LocalServer} from "./local_server.js";

const server = new LocalServer(8803);
const key = (number) => String(number + 100).padStart(64, "0");
const hash = (number) => createHash("sha256").update(key(number)).digest("hex");
const week = closedWeek();
const claim = async (number) => (await server.ask("POST", {}, key(number), "/me/prizes"))[1].prizes;

before(async () => {
	// Clove 1 to 12, the best first; 12 has no Google.
	const sql = [];
	for (let number = 1; number <= 12; number++) {
		sql.push(`INSERT INTO players (id, key_hash, name, joined, google) VALUES ('p${number}', '${hash(number)}', 'Clove ${number}', 1, ${number === 12 ? "NULL" : `'g${number}'`});`,
			`INSERT INTO scores VALUES ('greenwood.1', ${week}, 'p${number}', ${(1000 - number) * 100000}, 'nora//', 5);`,
			`INSERT INTO scores VALUES ('greenwood.1', 0, 'p${number}', ${(1000 - number) * 100000}, 'nora//', 5);`);
	}
	sql.push(`INSERT INTO phones VALUES ('${hash(50)}', 'p1'), ('${hash(51)}', 'p6');`,
		`INSERT INTO scores VALUES ('rush.1', ${week}, 'p5', 499000, 'nora//', 5);`,
		`INSERT INTO scores VALUES ('rush.1', ${week}, 'p1', 499000, 'nora//', 6);`,
		`INSERT INTO scores VALUES ('mine.1', ${week - 2}, 'p1', 60000000, 'nora//', 5);`,
		`INSERT INTO scores VALUES ('mine.1', ${week - 20}, 'p1', 60000000, 'nora//', 5);`,
		`INSERT INTO scores VALUES ('mine.1', ${week + 1}, 'p1', 60000000, 'nora//', 5);`,
		`INSERT INTO scores VALUES ('daily.1', ${week}, 'p11', 900, 'nora//', 5);`);
	await server.start(sql.join(""));
});

after(() => server.stop());

test("a week closes at noon on Monday", () => {
	const monday = Date.UTC(2026, 11, 28) / 1000;
	const before = weekOf(monday / 86400) - 1;
	assert.equal(closedWeek(monday), before - 1);
	assert.equal(closedWeek(monday + 43199), before - 1);
	assert.equal(closedWeek(monday + 43200), before);
	assert.equal(closedWeek(monday + 6 * 86400), before);
});

test("one prize for each week, for one phone", async () => {
	const first = [{week: week - 2, list: "mine.1", place: 1, petals: 30}, {week, list: "greenwood.1", place: 1, petals: 30}];
	assert.deepEqual(await claim(1), first, "the best of two, and one that waited");
	assert.deepEqual(await claim(1), first, "again, when the answer got lost");
	assert.deepEqual(await claim(50), [], "not on their other phone too");
	assert.deepEqual(await claim(5), [{week, list: "rush.1", place: 1, petals: 30}], "with the same points, whoever was first");
	const petals = [];
	for (const number of [2, 3, 4, 10, 11]) petals.push((await claim(number))[0].petals);
	assert.deepEqual(petals, [20, 15, 10, 10, 3]);
	assert.deepEqual(await claim(12), [], "only with Google");
	assert.equal((await server.ask("POST", {}, key(70), "/me/prizes"))[0], 404);
});

test("two phones at the same moment", async () => {
	assert.deepEqual((await Promise.all([claim(6), claim(51)])).map((one) => one.length).sort(), [0, 1], "only one gets it");
	await server.ask("DELETE", undefined, key(1));
	assert.equal(await claim(1), undefined, "gone with the player");
});

test("medals", async () => {
	const look = async (path, number) => (await server.ask("GET", undefined, number ? key(number) : "", `/lists/${path}`))[1];
	const {best, you} = await look("greenwood.1/all", 2);
	assert.deepEqual(best.slice(0, 5).map((one) => one.medal), [1, 2, 3, 1, undefined], "2, 3 and 4 moved up; 5 won the boss rush");
	assert.equal(you.medal, 1);
	assert.deepEqual((await look("marsh.1/all")).best, []);
});

test("too late for a week that is over", async () => {
	const day = (week * 7) - 3 + 6; // its Sunday
	const [status] = await server.ask("PUT", {list: "marsh.1", day: Math.max(day, today() - 7), points: 60_000_000, look: "nora//"}, key(9), "/me/scores");
	assert.equal(status, 200);
	assert.equal((await server.ask("GET", undefined, "", "/lists/marsh.1/all"))[1].best.length, 1, "it counts for all time");
	assert.deepEqual((await claim(9)).map((one) => [one.list, one.place]), [["greenwood.1", 8]], "but not for the prizes");
});
