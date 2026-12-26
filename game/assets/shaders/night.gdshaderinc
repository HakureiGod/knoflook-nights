// The light of the world, the same for ground, water and sprites. Colours are used exactly as they are
// drawn: the Compatibility renderer shows an unshaded colour unchanged in a low-resolution viewport.

global uniform vec3 world_light;  // white by day, blue at night
global uniform vec3 hero_position;
global uniform float lantern;  // how strong the light round the hero is: 0 by day
global uniform vec4 fire_light;  // the nearest fire: x, z, how far it reaches, how strong
global uniform sampler2D glow_map : hint_default_black, filter_linear, repeat_disable;  // the lamps of a mine
global uniform vec4 glow_area;  // its corner (x, z), its size in metres, and 0 where there are none

global uniform vec4 beam;  // the light of the Lantern: its angle, half its width, its reach, and how many beams (0: none)
global uniform vec2 beam_flash;  // a flash all round the hero: how far, how strong
global uniform sampler2D beam_ends : filter_linear, repeat_enable;  // per direction, where rock stops it, in parts of 16 metres

global uniform vec4 mist;  // fog banks: how far they drifted (x, z), whether there are any (above 1: it is everywhere), and how many metres stay clear round the hero

global uniform vec4 mist_edge;  // the end of the world: its middle (x, z), half its size, and how round its corners are

const vec3 MIST_COLOR = vec3(0.70, 0.80, 0.74);
const vec3 MIST_LIGHT = vec3(0.42, 0.47, 0.52);  // at least: it's never quite dark in there
const float MIST_MOST = 0.94;
const float MIST_STEPS = 5.0;

const vec3 BEAM_COLOR = vec3(1.55, 1.28, 0.86);
const vec3 BEAM_HAZE = vec3(0.13, 0.095, 0.035);  // it also makes dark things a little lighter
const float BEAM_EDGE = 0.14;  // metres
const vec3 FIRE_COLOR = vec3(1.35, 0.88, 0.5);
const vec3 FIRE_MOST = vec3(1.2, 0.85, 0.5);
const vec3 LANTERN_COLOR = vec3(1.0, 0.86, 0.62);
const float LANTERN_REACH = 5.5;

// How much of that light falls here. In steps, and with an edge of pixels, like the rest.
float beam_at(vec3 place) {
	vec2 away = (floor(place.xz * 16.0) + 0.5) / 16.0 - hero_position.xz;
	float far = length(away);
	if ((beam.w < 0.5 || far >= beam.z) && (beam_flash.y <= 0.0 || far >= beam_flash.x)) {
		return 0.0;
	}
	float turn = atan(away.y, away.x);
	if (texture(beam_ends, vec2(turn / 6.2831853 + 0.5 / 128.0, 0.5)).r * 16.0 < far) {
		return 0.0;
	}
	float amount = 0.0;
	if (beam_flash.y > 0.0 && far < beam_flash.x) {
		amount = beam_flash.y * (1.0 - floor(far / beam_flash.x * 3.0) * 0.25);
	}
	if (beam.w > 0.5 && far < beam.z) {
		float apart = 6.2831853 / beam.w;
		float inside = (beam.y - abs(mod(turn - beam.x + apart * 0.5, apart) - apart * 0.5)) * far;
		inside = min(inside, beam.z - far);
		bool checker = mod(floor(place.x * 16.0) + floor(place.z * 16.0), 2.0) > 0.5;
		if (inside > BEAM_EDGE || (inside > 0.0 && checker)) {
			amount = max(amount, 1.0 - floor(far / beam.z * 4.0) * 0.17);
		}
	}
	return amount;
}

float mist_hash(vec2 at) {
	vec3 p = fract(vec3(at.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float mist_noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = at - cell;
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(mist_hash(cell), mist_hash(cell + vec2(1.0, 0.0)), part.x),
		mix(mist_hash(cell + vec2(0.0, 1.0)), mist_hash(cell + vec2(1.0, 1.0)), part.x), part.y);
}

// How thick the fog is here, 0 to 1.
float mist_at(vec2 at) {
	vec2 from = at - mist.xy;
	float bank = mist_noise(from / vec2(17.0, 11.0)) * 0.72 + mist_noise((from + mist.xy * 0.45) / vec2(5.5, 3.6)) * 0.28;
	vec2 out_there = abs(at - mist_edge.xy) - (mist_edge.z - mist_edge.w);
	float beyond = length(max(out_there, 0.0)) + min(0.0, max(out_there.x, out_there.y)) - mist_edge.w;
	bank += smoothstep(2.0, 11.0, beyond) * 0.7;
	return smoothstep(0.5, 0.63, bank + (mist.z - 1.0) * 0.6) * smoothstep(mist.w, mist.w + 3.0, distance(at, hero_position.xz)) * MIST_MOST;
}

vec3 in_mist(vec3 color, float thick, vec3 light) {
	return mix(color, MIST_COLOR * max(light, MIST_LIGHT), thick);
}

vec3 light_at(vec3 place) {
	float near = 1.0 - smoothstep(0.8, LANTERN_REACH, distance(place.xz, hero_position.xz));
	vec3 light = mix(world_light, LANTERN_COLOR, near * lantern);
	float by_fire = 1.0 - smoothstep(0.1, 1.0, distance(place.xz, fire_light.xy) / max(fire_light.z, 0.01));
	if (glow_area.w > 0.0) {
		light = max(light, texture(glow_map, (place.xz - glow_area.xy) / glow_area.z).rgb);
	}
	return max(light, min(FIRE_COLOR * by_fire * fire_light.w, FIRE_MOST));  // by day you hardly see it
}

vec3 clearly_lit(vec3 color, vec3 place) {
	float beamed = beam_at(place);
	return BEAM_HAZE * beamed + color * max(light_at(place), BEAM_COLOR * beamed);
}

// For something that stands here: all of it is as deep in the fog as its foot.
vec3 lit_whole(vec3 color, vec3 place) {
	vec3 seen = clearly_lit(color, place);
	return mist.z > 0.5 ? in_mist(seen, mist_at(place.xz), light_at(place)) : seen;
}

// For the ground: the fog has edges of pixels.
vec3 lit(vec3 color, vec3 place) {
	vec3 seen = clearly_lit(color, place);
	if (mist.z < 0.5) {
		return seen;
	}
	vec2 cell = floor(place.xz * 8.0);
	vec2 a = mod(cell, 2.0);
	float order = mod(3.0 * a.y + 2.0 * a.x - 4.0 * a.x * a.y + 4.0, 4.0) * 0.25;
	float thick = mist_at((cell + 0.5) / 8.0);
	return in_mist(seen, floor(thick * MIST_STEPS + order * 0.7) / MIST_STEPS, light_at(place));
}
