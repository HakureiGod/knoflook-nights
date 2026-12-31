shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Flat pictures standing in the 3D world, always facing the camera, many in one go (MultiMesh).
//
// Each one is placed on whole game pixels and keeps its own size, however far away it is: one pixel of the
// picture is always one game pixel. Only what the camera flies right past grows. How high it is above the ground is
// in such pixels too, so what floats above somebody stays there. The whole picture has the distance of its foot:
// whoever stands further back is drawn behind, without sorting.
// One that is scaled in its MultiMesh is that much bigger.
// INSTANCE_CUSTOM: where the picture is in the sheet, in pixels (x, y, width, height). With FLASH added
// to the width it is drawn white, except for its outline, for enemies that are hit. With FLASH added to
// the height it keeps its own colour in the dark, for small dark ones you have to see coming. With FLASH
// added to x, fog flows round it. With FLASH added to y it is drawn in front of the rock it is in, and with two times
// FLASH you can see through half of it as well. With a width below 0 it is made of ice.

#include "res://assets/shaders/night.gdshaderinc"
#include "res://assets/shaders/fog.gdshaderinc"

uniform sampler2D sheet : filter_nearest, repeat_disable;
uniform float forward = 0.0;  // drawn as if this many metres nearer: keeps the hero visible in a crowd

uniform float can_hide = 1.0;  // 0: these never get a hole in front of the hero

uniform float glow : hint_range(0.0, 1.0) = 0.0;  // how much of its own colour stays in the dark
uniform float fog_anger : hint_range(0.0, 1.0) = 0.0;  // the colour of fog: from purple to red

// A green wave that runs up over the picture itself: 0 is at its feet, 1 is gone past its top. Below 0: none.
uniform float heal_wave = -1.0;

const float WAVE_WIDE = 9.0;  // pixels, from its light front to the end of its tail
const vec3 WAVE_FRONT = vec3(0.90, 1.0, 0.76);
const vec3 WAVE_GREEN = vec3(0.42, 0.88, 0.36);
const float PIXELS_PER_METRE = 16.0;
const float FLOWN_PAST = 0.5;  // much nearer than anything in a night: from there on it grows
const float DEEP = 3.0;  // metres; lower than this is another floor, below the ground
const float FLASH = 1024.0;
const float CLEAR = 1.0;  // how much of its own colour that is
const float OUT_OF_ROCK = 4.5;  // metres nearer
const float GIANT = 110.0;  // pictures this wide come a little nearer, so a tree does not hide them
const float GIANT_FORWARD = 1.8;  // less than the hero
const float BOSS_TALL = 50.0;  // so do clear ones this high, like the Treant
const float GIANT_BELOW = 42.0;  // pixels of its fog that hang below its foot
const float TALL = 24.0;  // only pictures this high can hide the hero
const float HERO_MIDDLE = 10.0;  // pixels above the hero's feet
const float SEE_THROUGH = 21.0;  // round hole in front of the hero, in pixels

global uniform sampler2D wade_map : filter_nearest, repeat_disable;  // red: shallow water
global uniform vec4 wade_area;  // its corner (x, z), its size in metres, and 0 where there is none

const float WADES = 4.0;  // pixels that are under water there
const float WADES_BELOW = 0.2;  // metres; who is higher up stays dry
const vec3 FOAM = vec3(0.60, 0.74, 0.62);

varying flat vec3 foot;
varying flat float under;  // pixels under water
varying flat float hides_hero;
varying flat float is_white;
varying flat float is_clear;
varying flat float is_ice;
varying flat float is_ghost;
varying flat float has_fog;
varying flat float fog_seconds;
varying flat vec2 picture_size;
varying vec2 in_picture;
varying vec2 from_hero;

void vertex() {
	vec2 size = INSTANCE_CUSTOM.zw;
	is_ice = 1.0 - step(0.0, size.x);
	size.x = abs(size.x);
	is_white = step(FLASH, size.x);
	size.x -= is_white * FLASH;
	is_clear = step(FLASH, size.y);
	size.y -= is_clear * FLASH;
	float in_rock = floor(INSTANCE_CUSTOM.y / FLASH);
	is_ghost = step(1.5, in_rock);
	foot = MODEL_MATRIX[3].xyz;
	float high = foot.y > -DEEP ? foot.y : 0.0;  // above the ground
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(foot.x, foot.y - high, foot.z, 1.0);
	vec4 hero_clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(hero_position, 1.0);
	// One metre in game pixels at this distance (the same trick works without perspective).
	float metre = PROJECTION_MATRIX[1][1] / clip.w * VIEWPORT_SIZE.y * 0.5;
	metre = sign(metre) * PIXELS_PER_METRE * max(1.0, abs(metre) / PIXELS_PER_METRE - FLOWN_PAST);
	float grown = length(MODEL_MATRIX[0].xyz);
	vec2 pixels = max(vec2(1.0), round(size * grown * abs(metre) / PIXELS_PER_METRE));
	vec2 up = vec2(1.0, sign(metre));

	vec2 middle = clip.xy / clip.w * 0.5 * VIEWPORT_SIZE + vec2(0.0, high * metre * VIEW_MATRIX[1].y);
	float below = size.x > GIANT ? round(GIANT_BELOW * abs(metre) / PIXELS_PER_METRE) : 0.0;
	under = 0.0;
	if (wade_area.w > 0.0 && foot.y < WADES_BELOW) {
		float shallow = textureLod(wade_map, (foot.xz - wade_area.xy) / wade_area.z, 0.0).r;
		under = shallow > 0.5 ? min(WADES, floor(size.y * 0.25)) : 0.0;
		below += round(under * grown * abs(metre) / PIXELS_PER_METRE);
	}
	vec2 corner = vec2(round(middle.x - pixels.x * 0.5), round(middle.y) - below * up.y);
	vec2 at = corner + vec2(UV.x, 1.0 - UV.y) * pixels * up;
	from_hero = at - hero_clip.xy / hero_clip.w * 0.5 * VIEWPORT_SIZE - vec2(0.0, HERO_MIDDLE) * up;
	hides_hero = (can_hide > 0.5 && size.y >= TALL && foot.z > hero_position.z + 0.3) ? 1.0 : 0.0;
	vec4 nearer = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(foot, 1.0) + vec4(0.0, 0.0, forward + max(step(GIANT, size.x), is_clear * step(BOSS_TALL, size.y)) * GIANT_FORWARD + min(in_rock, 1.0) * OUT_OF_ROCK, 0.0));
	POSITION = vec4(at / (0.5 * VIEWPORT_SIZE), nearer.z / nearer.w, 1.0);

	vec2 start = INSTANCE_CUSTOM.xy;
	start.y -= in_rock * FLASH;
	has_fog = step(FLASH, start.x);
	start.x -= has_fog * FLASH;
	picture_size = size;
	in_picture = UV * size;
	fog_seconds = TIME + (size.x > GIANT ? 0.0 : mod(float(INSTANCE_ID) * 3.7, 40.0));  // each its own
	UV = (start + UV * size) / vec2(textureSize(sheet, 0));
}

void fragment() {
	vec4 color = texture(sheet, UV);
	if (in_picture.y > picture_size.y - under) {
		discard;
	}
	if (has_fog > 0.5 && !is_face(color)) {
		color = fog(in_picture, picture_size, picture_size.x > GIANT ? 2.0 : 1.0, fog_seconds, fog_anger);
	}
	bool checker = mod(floor(FRAGCOORD.x) + floor(FRAGCOORD.y), 2.0) > 0.5;
	if (color.a < 0.5 || (is_ghost > 0.5 && checker) || (hides_hero > 0.5 && checker && length(from_hero) < SEE_THROUGH)) {
		discard;
	}
	if (has_fog > 0.5 && picture_size.x > GIANT) {  // the giant opens up round the hero, whoever is in front
		float away = length(from_hero);
		if (away < SEE_THROUGH * 0.75 || (checker && away < SEE_THROUGH * 1.25)) {
			discard;
		}
	}
	float is_outline = 1.0 - step(0.3, max(color.r, max(color.g, color.b)));
	// Pixels that are a little see-through in the picture shine by themselves, like the eyes in the dark.
	float shines = max(max(glow, is_clear * CLEAR), 1.0 - step(0.9, color.a));
	ALBEDO = mix(mix(lit_whole(color.rgb, foot), color.rgb, shines), vec3(1.0), is_white * (1.0 - is_outline));
	if (is_ice > 0.5) {
		float light = dot(color.rgb, vec3(0.3, 0.5, 0.2)) * 1.3 + (1.0 - in_picture.y / picture_size.y) * 0.25;
		vec3 ice = mix(vec3(0.20, 0.46, 0.80), vec3(0.88, 0.98, 1.0), floor(clamp(light, 0.0, 1.0) * 4.0 + 0.5) / 4.0);
		ice = mix(ice, vec3(0.08, 0.22, 0.46), is_outline);
		ALBEDO = mix(lit_whole(ice, foot), ice, 0.6);
	}
	if (under > 0.0 && in_picture.y > picture_size.y - under - 1.0) {
		ALBEDO = lit_whole(FOAM, foot);
	}
	if (heal_wave >= 0.0) {
		float tall = picture_size.y;
		float behind = floor(heal_wave * (tall + WAVE_WIDE)) - floor(tall - in_picture.y);
		if (behind >= 0.0 && behind < WAVE_WIDE) {
			float fades = 1.0 - behind / WAVE_WIDE;
			ALBEDO = behind < 2.0 ? WAVE_FRONT : mix(ALBEDO, WAVE_GREEN, 0.9 * fades);
		}
	}
}
