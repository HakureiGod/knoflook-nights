// The lists and what counts as a possible score.
//
// A list is called after its rules: "rush.1". When a change makes the game much easier or harder, the game gives its
// rules a new number, and so a new list begins.

export const SHOWN = 50;
const DAY = 86_400;
const DAYS_LATE = 7; // a score may wait on a phone without internet
const RUSH_BOSS = 100_000; // points for a boss; every second takes one off
const NIGHT_SECOND = 100_000; // points for a second; every enemy adds one
const LONGEST_NIGHT = 6 * 3600;
const KILLS = 100; // in a second, at most

// The longest night wins, and then who beat more enemies. Every place has its own list.
const NIGHT = {
	mostPoints: LONGEST_NIGHT * NIGHT_SECOND,
	isPossible: (points) => points % NIGHT_SECOND <= Math.floor(points / NIGHT_SECOND) * KILLS && points >= NIGHT_SECOND,
	periods: (day) => day === 0 ? [0] : [0, weekOf(day)],
	hasOld: true,
};

const KINDS = {
	greenwood: NIGHT,
	mine: NIGHT,
	marsh: NIGHT,
	daily: {
		mostPoints: 20_000,
		isPossible: () => true,
		periods: (day) => [day],
	},
	rush: {
		mostPoints: 10 * RUSH_BOSS,
		// Every boss takes at least a few seconds.
		isPossible: (points) => {
			const bosses = Math.ceil(points / RUSH_BOSS);
			return bosses * RUSH_BOSS - points >= bosses * 5;
		},
		periods: (day) => day === 0 ? [0] : [0, weekOf(day)],
		hasOld: true,
	},
};

/** With prizes for the best of each week. A list with new rules has to come here too. */
export const WEEKLY = ["greenwood.1", "mine.1", "marsh.1", "rush.1"];

export function today() {
	return Math.floor(Date.now() / 1000 / DAY);
}

/** Weeks begin on Monday; 1 January 1970 was a Thursday. */
export function weekOf(day) {
	return Math.floor((day + 3) / 7);
}

function kindOf(list) {
	return typeof list === "string" && /^[a-z]{1,10}\.[1-9][0-9]{0,3}$/.test(list) ? KINDS[list.split(".")[0]] : undefined;
}

/** What came from a phone as {list, periods, isOfWeek, points, look}, or null when it can't be true. */
export function readScore(sent) {
	const kind = kindOf(sent?.list);
	if (!kind) return null;
	const {list, day, points, look} = sent;
	if (!Number.isInteger(points) || points < 1 || points > kind.mostPoints || !kind.isPossible(points)) return null;
	const isOld = day === 0 && kind.hasOld; // from before there were lists: nobody knows on which day
	// It can be tomorrow already where they live.
	if (!isOld && (!Number.isInteger(day) || day < today() - DAYS_LATE || day > today() + 1)) return null;
	if (typeof look !== "string" || !/^[a-z0-9_\/]{1,80}$/.test(look)) return null;
	return {list, periods: kind.periods(day), isOfWeek: (period) => kind !== KINDS.daily && period !== 0, points, look};
}

/** "/lists/rush.1/week" and "/lists/daily.1/20800" as {list, period, isOfFriends}, or null. With "/friends" behind it: only them. */
export function readPath(path) {
	const [, , list, when, who] = path.split("/");
	const isOfFriends = who === "friends";
	const kind = kindOf(list);
	if (!kind || path.split("/").length !== (isOfFriends ? 5 : 4)) return null;
	if (kind === KINDS.daily) return /^[0-9]{1,6}$/.test(when) ? {list, period: Number(when), isOfFriends} : null;
	return when === "all" ? {list, period: 0, isOfFriends} : when === "week" ? {list, period: weekOf(today()), isOfFriends} : null;
}
