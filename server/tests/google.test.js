// Signing in, with a Google that is on this computer too.
import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import {createServer} from "node:http";
import {after, before, test} from "node:test";
import {LocalServer} from "./local_server.js";

const server = new LocalServer(8801);
const HOME = server.home;
const ask = (method, body, key, path = "/me") => server.ask(method, body, key, path);

// The code it gets back is who somebody says they are.
const GOOGLE = "http://127.0.0.1:8802";
const asked = [];
let audience = "game";
const google = createServer(async (request, reply) => {
	let text = "";
	for await (const part of request) text += part;
	const sent = Object.fromEntries(new URLSearchParams(text));
	asked.push(sent);
	const about = {iss: "https://accounts.google.com", aud: audience, sub: sent.code, exp: Date.now() / 1000 + 60};
	const isRight = sent.client_secret === "hush" && sent.code !== "wrong";
	reply.writeHead(isRight ? 200 : 400, {"Content-Type": "application/json"});
	reply.end(JSON.stringify(isRight ? {id_token: `x.${Buffer.from(JSON.stringify(about)).toString("base64url")}.x`} : {error: "invalid_grant"}));
});

before(async () => {
	google.listen(8802);
	await server.start("", ["GOOGLE_CLIENT_ID:game", "GOOGLE_CLIENT_SECRET:hush", `GOOGLE_TOKEN:${GOOGLE}/token`]);
});

after(() => {
	google.close();
	server.stop();
});

/** Opens the page and says yes: {state, cookie, there}. */
async function goToGoogle(key) {
	const [status, {url, word}] = await ask("POST", {}, key, "/google");
	assert.equal(status, 200);
	const page = await (await fetch(url)).text();
	assert.ok(page.includes(word), "the same words as in the game");
	const reply = await fetch(url, {method: "POST", headers: {Origin: HOME}, redirect: "manual"});
	assert.equal(reply.status, 303);
	const there = new URL(reply.headers.get("Location"));
	return {url, there, state: there.searchParams.get("state"), cookie: reply.headers.get("Set-Cookie").split(";")[0]};
}

const comeBack = async ({state, cookie}, more) => {
	const reply = await fetch(`${HOME}/google/back?state=${state}&${more}`, {headers: {Cookie: `other=1; ${cookie}`}});
	return [reply.status, await reply.text()];
};

async function signIn(key, account) {
	const visit = await goToGoogle(key);
	await comeBack(visit, `code=${account}`);
	return (await ask("GET", undefined, key, "/google"))[1];
}

test("two phones become one player with Google", async () => {
	const [first, second, third] = ["b1", "b2", "b3"].map((part) => part.repeat(32));
	const day = Math.floor(Date.now() / 86_400_000);
	const score = (key, list, points) => ask("PUT", {list, day, points, look: "nora//"}, key, "/me/scores");
	const [, nora] = await ask("PUT", {name: "Nora"}, first);
	await score(first, "daily.8", 500);
	await score(first, "daily.7", 100);
	assert.deepEqual(await ask("GET", undefined, first, "/google"), [200, {result: "none", name: "Nora"}]);
	assert.deepEqual(await signIn(first, "111"), {result: "done", name: "Nora"});
	assert.deepEqual((await ask("GET", undefined, first))[1], {...nora, google: true});
	assert.equal(asked.at(-1).redirect_uri, `${HOME}/google/back`);

	await ask("PUT", {name: "Other"}, second);
	await score(second, "daily.8", 300);
	await score(second, "daily.7", 900);
	const friend = "b9".repeat(32);
	await ask("PUT", {name: "Friend"}, friend);
	const {code} = (await ask("GET", undefined, friend, "/me/friends"))[1];
	await ask("POST", {code}, second, "/me/friends");
	const [waits] = (await ask("GET", undefined, friend, "/me/friends"))[1].asked;
	await ask("PUT", {id: waits.id, yes: true}, friend, "/me/friends");
	await ask("POST", {id: "all"}, friend, "/me/gifts");
	assert.deepEqual(await signIn(second, "111"), {result: "done", name: "Nora"}, "the name of the account");
	assert.deepEqual((await ask("GET", undefined, first, "/me/friends"))[1].friends.map((one) => one.name), ["Friend"], "friends come along");
	assert.equal((await ask("GET", undefined, first, "/me/friends"))[1].gifts.length, 1, "and a gift that waited");
	assert.deepEqual((await ask("GET", undefined, friend, "/me/friends"))[1].friends.map((one) => one.name), ["Nora"], "from both sides");
	await ask("DELETE", undefined, friend);
	assert.equal((await ask("GET", undefined, second))[1].id, nora.id);
	for (const [list, points] of [["daily.8", 500], ["daily.7", 900]]) {
		const {best} = (await ask("GET", undefined, first, `/lists/${list}/${day}`))[1];
		assert.deepEqual(best.map((one) => [one.name, one.points]), [["Nora", points]], "once, with the best of both");
	}
	assert.deepEqual(await signIn(third, "111"), {result: "done", name: "Nora"}, "a new phone without a name");
	await ask("PUT", {name: "Nora Two"}, third);
	assert.equal((await ask("GET", undefined, first))[1].name, "Nora Two", "on all of them");
	assert.deepEqual(await signIn(second, "222"), {result: "other", name: "Nora Two"}, "it stays with the first account");
	await ask("DELETE", undefined, second);
	for (const key of [first, second, third]) assert.equal((await ask("GET", undefined, key))[0], 404, "gone everywhere");
});

test("first Google, then a name", async () => {
	const [first, second] = ["c1", "c2"].map((part) => part.repeat(32));
	assert.deepEqual(await signIn(first, "333"), {result: "new", name: ""});
	const [, made] = await ask("PUT", {name: "Clove"}, first);
	assert.equal(made.google, true);
	assert.deepEqual(await signIn(second, "333"), {result: "done", name: "Clove"});
	await ask("DELETE", undefined, first);
});

test("nobody gets in with a trick", async () => {
	const key = "d1".repeat(32);
	await ask("PUT", {name: "Trick"}, key);
	const isIn = async () => (await ask("GET", undefined, key))[1].google;
	assert.equal((await ask("POST", {}, "", "/google"))[0], 401);
	const visit = await goToGoogle(key);
	for (const headers of [{}, {Origin: "https://bad.example"}]) {
		const reply = await fetch(visit.url, {method: "POST", headers, redirect: "manual"});
		assert.equal(reply.status, 400, "the words can't be skipped");
	}
	assert.equal((await comeBack({...visit, cookie: "a=b"}, "code=444"))[0], 400, "another browser");
	assert.equal((await comeBack({...visit, state: "0".repeat(64)}, "code=444"))[0], 400, "another visit");
	assert.equal(await isIn(), false);
	await comeBack(visit, "code=444");
	assert.equal(await isIn(), true);
	assert.equal(visit.there.searchParams.get("code_challenge"),
		createHash("sha256").update(asked.at(-1).code_verifier).digest("base64url"), "the proof that belongs to it");
	assert.equal(visit.there.searchParams.get("scope"), "openid", "nothing more is asked");
	assert.equal((await comeBack(visit, "code=555"))[0], 400, "only once");
	await ask("DELETE", undefined, key);

	await ask("PUT", {name: "Trick"}, key);
	assert.equal((await signIn(key, "wrong")).result, "failed");
	const refused = await goToGoogle(key);
	await comeBack(refused, "error=access_denied");
	assert.equal((await ask("GET", undefined, key, "/google"))[1].result, "failed");
	audience = "another game";
	assert.equal((await signIn(key, "666")).result, "failed");
	audience = "game";
	assert.equal(await isIn(), false);
	assert.equal((await fetch(`${HOME}/google/go?s=nonsense`)).status, 400);
	assert.equal((await fetch(`${HOME}/google/else`)).status, 404);
	await ask("DELETE", undefined, key);
});
