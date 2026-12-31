// How hot the big fire in the village is, in logs. The game has the same numbers: see village_view.gd.

export const HOTTEST = 40;
const COOLS = 0.1; // logs a second

/** What is left after a while of a fire that was this hot. */
export const cooled = (fire, at) => fire ? Math.max(0, fire.heat - Math.max(0, at - fire.at) / 1000 * COOLS) : 0;
