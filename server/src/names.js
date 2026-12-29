// Which names are allowed. The game checks the length and the letters too, but only the server knows the words.

export const SHORTEST = 3;
export const LONGEST = 14;

const LETTERS = /^[A-Za-z0-9 _.\-]+$/;

// Not allowed anywhere in a name, also when it is written in another way ("5h1t").
const ANYWHERE = [
	"fuck", "shit", "bitch", "nigger", "nigga", "faggot", "cunt", "whore", "slut", "penis", "vagina", "porn", "hitler",
	"nazi", "rapist", "pedo", "retard", "dildo", "blowjob", "handjob", "asshole", "bastard", "wank", "jizz", "tranny",
	"holocaust", "suicide", "killyourself",
	"kanker", "tering", "tyfus", "hoer", "neuk", "klootzak", "eikel", "mongool", "flikker", "godver", "kutwijf", "pijpen",
	"verkracht", "zelfmoord",
];
// Too short or too common inside other words, so only as a word of their own.
const AS_A_WORD = [
	"ass", "tit", "tits", "cum", "sex", "fag", "dick", "cock", "rape", "coon", "spic", "chink", "dyke", "kys", "anal", "anus",
	"kut", "lul", "homo", "neger", "nikker", "pik", "slet", "jood", "pussy", "piss", "heil", "kkk",
];
// Nobody can pretend to be the game.
const TAKEN = ["admin", "moderator", "knoflooknights", "developer", "server", "official"];
// Harmless words with a bad one in them.
const FINE = ["scunthorpe", "wateringcan", "watering", "entering", "centering", "mastering", "fostering", "buttering",
	"catering", "lettering", "wandering", "torpedo", "schoenmaker", "swank", "schoer", "nigeria"];

const LOOKS_LIKE = {0: "o", 1: "i", 3: "e", 4: "a", 5: "s", 7: "t", 8: "b"};

/** The name without extra spaces, or null when it isn't allowed. */
export function clean(name) {
	if (typeof name !== "string") return null;
	const neat = name.trim().replace(/ +/g, " ");
	if (neat.length < SHORTEST || neat.length > LONGEST || !LETTERS.test(neat) || !/[A-Za-z0-9]/.test(neat)) return null;
	return isRude(neat) ? null : neat;
}

function isRude(name) {
	const plain = name.toLowerCase().replace(/[0134578]/g, (one) => LOOKS_LIKE[one]);
	const words = plain.split(/[^a-z]+/).filter(Boolean);
	if (words.some((word) => AS_A_WORD.includes(word) || AS_A_WORD.includes(shorten(word)))) return true;
	let whole = words.join("");
	if (AS_A_WORD.includes(whole) || TAKEN.some((word) => whole.includes(word))) return true;
	for (const word of FINE) whole = whole.replaceAll(word, "-");
	return ANYWHERE.some((word) => whole.includes(word) || shorten(whole).includes(shorten(word)));
}

/** "fuuuck" and "fuck" are the same word. */
function shorten(word) {
	return word.replace(/(.)\1+/g, "$1");
}
