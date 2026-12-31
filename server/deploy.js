// Puts the server online. GitHub does this at every change to main; it needs CLOUDFLARE_API_TOKEN and
// CLOUDFLARE_ACCOUNT_ID. What it prints is public, so it never shows names or email addresses.
import {spawnSync} from "node:child_process";
import {randomBytes} from "node:crypto";
import {readFileSync, rmSync, writeFileSync} from "node:fs";

// Something else may have been copied along with them, such as a line break.
const tokens = (process.env.CLOUDFLARE_API_TOKEN ?? "").match(/[\w-]{40,}/g) ?? [];
const account = (process.env.CLOUDFLARE_ACCOUNT_ID ?? "").match(/[0-9a-f]{32}/)?.[0];
let token = tokens[0];
// For signing in with Google; without them everything else still works.
const google = {
	GOOGLE_CLIENT_ID: (process.env.GOOGLE_CLIENT_ID ?? "").match(/[\w-]+\.apps\.googleusercontent\.com/)?.[0],
	GOOGLE_CLIENT_SECRET: (process.env.GOOGLE_CLIENT_SECRET ?? "").match(/[\w-]{20,}/)?.[0],
};
const hasGoogle = Boolean(google.GOOGLE_CLIENT_ID && google.GOOGLE_CLIENT_SECRET);
const SUBDOMAIN = "knofnights"; // of the account; the game has the whole address in project.godot
const OWN_CONFIG = "wrangler.deploy.json";
const OWN_SECRETS = "secrets.deploy.json";

function stop(why) {
	console.log(`::error::${why}`);
	process.exit(1);
}

async function ask(path, method = "GET", body = undefined) {
	const reply = await fetch(`https://api.cloudflare.com/client/v4/accounts/${account}${path}`, {
		method, headers: {Authorization: `Bearer ${token}`, "Content-Type": "application/json"}, body: JSON.stringify(body),
	});
	const answer = await reply.json().catch(() => ({}));
	return {ok: reply.ok && answer.success, status: reply.status, result: answer.result, codes: (answer.errors ?? []).map((e) => e.code)};
}

function wrangler(...words) {
	const run = spawnSync("node_modules/.bin/wrangler", [...words, "--config", OWN_CONFIG], {
		encoding: "utf8", env: {...process.env, CLOUDFLARE_API_TOKEN: token, CLOUDFLARE_ACCOUNT_ID: account, WRANGLER_SEND_METRICS: "false", CI: "1"},
	});
	const text = (run.stdout + run.stderr).replace(/[^\s"'│]+@[^\s"'│]+/g, "***").replace(/^.*Account.*$/gm, "***");
	console.log(text);
	if (run.status !== 0) stop(`wrangler ${words[0]} failed`);
	return text;
}

if (!token || !account) stop("The secrets CLOUDFLARE_API_TOKEN and CLOUDFLARE_ACCOUNT_ID are needed. See README.md.");

console.log(`Possible keys in CLOUDFLARE_API_TOKEN: ${tokens.length}`);
let address;
for (token of tokens) {
	address = await ask("/workers/subdomain");
	if (![400, 401, 403].includes(address.status)) break;
}
if (!address.ok && [400, 401, 403].includes(address.status)) stop(`Cloudflare refuses the key (${address.status}, ${address.codes}).`);
// Players can see the address, and Cloudflare may name an account after its owner. So another name stops here, unseen.
if (address.result?.subdomain !== SUBDOMAIN) stop(`The account's workers.dev name isn't "${SUBDOMAIN}".`);

const config = JSON.parse(readFileSync("wrangler.json", "utf8"));
const database = config.d1_databases[0];
const found = await ask(`/d1/database?name=${database.database_name}`);
if (!found.ok) stop(`Cloudflare doesn't show the databases (${found.status}, ${found.codes}). Does the key have D1: Edit?`);
let id = found.result.find((one) => one.name === database.database_name)?.uuid;
if (!id) {
	console.log("Making the database.");
	const made = await ask("/d1/database", "POST", {name: database.database_name});
	if (!made.ok) stop(`No database could be made (${made.status}, ${made.codes}).`);
	id = made.result.uuid;
}
database.database_id = id;
writeFileSync(OWN_CONFIG, JSON.stringify(config));
try {
	wrangler("d1", "migrations", "apply", "DB", "--remote");
	if (hasGoogle) writeFileSync(OWN_SECRETS, JSON.stringify(google));
	wrangler("deploy", ...(hasGoogle ? ["--secrets-file", OWN_SECRETS] : []));
} finally {
	rmSync(OWN_CONFIG);
	rmSync(OWN_SECRETS, {force: true});
}

const home = `https://${config.name}.${SUBDOMAIN}.workers.dev`;
for (let tries = 0; ; tries++) { // a new address takes a while
	const reply = await fetch(`${home}/me`).catch(() => null);
	if (reply?.status === 401) break;
	if (tries === 24) stop(`${home} doesn't answer (${reply?.status}).`);
	await new Promise((done) => setTimeout(done, 5000));
}

// Somebody comes and goes again, with the real database.
const headers = {Authorization: `Bearer ${randomBytes(32).toString("hex")}`};
const came = await fetch(`${home}/me`, {method: "PUT", headers, body: JSON.stringify({name: "Test Clove"})});
const player = await came.json();
const day = Math.floor(Date.now() / 86_400_000);
await fetch(`${home}/me/scores`, {method: "PUT", headers, body: JSON.stringify({list: "daily.9999", day, points: 7, look: "nora//"})});
const list = await (await fetch(`${home}/lists/daily.9999/${day}`, {headers})).json();
const prizes = await (await fetch(`${home}/me/prizes`, {method: "POST", headers})).json();
const {code, gifts} = await (await fetch(`${home}/me/friends`, {headers})).json();
const village = await new Promise((done) => {
	const line = new WebSocket(`${home.replace("http", "ws")}/village?look=nora//`, ["knoflook", `key.${headers.Authorization.slice(7)}`]);
	line.onmessage = ({data}) => { line.close(); done(JSON.parse(data)); };
	line.onerror = () => done(null);
	setTimeout(() => done(null), 15_000);
});
const {winners} = await (await fetch(`${home}/winners`)).json();
const left = await fetch(`${home}/me`, {method: "DELETE", headers});
const after = await fetch(`${home}/me`, {headers});
if (player.name !== "Test Clove" || list.you?.points !== 7 || prizes.prizes?.length !== 0 || code?.length !== 6 || gifts?.length !== 0 || !village?.you || !Array.isArray(winners) || !left.ok || after.status !== 404) {
	stop(`A test player didn't work (${came.status}, ${left.status}, ${after.status}, village ${Boolean(village?.you)}).`);
}
console.log(`The server is online: ${home}`);

if (!hasGoogle) {
	console.log("::warning::Signing in with Google is off: GOOGLE_CLIENT_ID and GOOGLE_CLIENT_SECRET aren't both there.");
	process.exit();
}
// Does Google know this game, its address and its secret? It says so without anybody signing in.
const visit = await fetch(`${home}/google`, {method: "POST", headers});
if (!visit.ok) stop(`The server can't begin a sign-in (${visit.status}).`);
const {url} = await visit.json();
const away = await fetch(url, {method: "POST", headers: {Origin: home}, redirect: "manual"});
const there = away.headers.get("Location");
if (away.status !== 303 || !there) stop(`The server doesn't go to Google (${away.status}).`);
const first = await fetch(there, {redirect: "manual"});
const problem = new URL(first.headers.get("Location") ?? there, there).searchParams.get("authError");
if (problem) {
	const why = Buffer.from(problem, "base64").toString().match(/redirect_uri_mismatch|invalid_client|deleted_client|[a-z]+_[a-z_]+/)?.[0];
	stop(`Google refuses the game: ${why}. The address it has to know is ${home}/google/back`);
}
const tried = await fetch("https://oauth2.googleapis.com/token", {method: "POST", body: new URLSearchParams({
	client_id: google.GOOGLE_CLIENT_ID, client_secret: google.GOOGLE_CLIENT_SECRET, code: "nobody", grant_type: "authorization_code",
	redirect_uri: `${home}/google/back`,
})});
const {error} = await tried.json();
if (error !== "invalid_grant") stop(`Google refuses the secret: ${error}.`); // a wrong code is what it should complain about
console.log("Google knows the game.");
