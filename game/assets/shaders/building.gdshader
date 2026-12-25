shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Walls and floors of a building. Every point has the distance of the ground below it, just like the sprites:
// so whoever stands in front of a wall is drawn whole, and whoever stands behind it is hidden by it. Only round
// the hero it opens up, like the trees do.

#include "res://assets/shaders/night.gdshaderinc"

uniform sampler2D picture : filter_nearest, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tint_part = 0.0;
uniform float strength = 1.0;  // of the light painted on the stones

uniform float dark = 1.0;  // how light it is far from any candle
uniform vec4 candles[8];  // x, z, how brightly it burns

uniform vec3 cold_light = vec3(0.0);  // the lantern of the Gravekeeper: x, z, how brightly it burns

const float COLD_REACH = 3.6;  // metres
const vec3 COLD = vec3(0.12, 0.5, 0.85);
const float REACH = 5.5;  // metres, of a candle
const vec3 GLOW = vec3(1.0, 0.72, 0.42);
uniform float see_through = 21.0;  // round hole in front of the hero, in pixels
const float OPEN = 13.0;  // the middle of it, without a pattern
const float HERO_MIDDLE = 0.6;  // metres above the hero's feet
const float FLOOR = 0.1;  // metres; what lies this low hides nobody

varying vec3 place;
varying vec3 warm;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float glow = 0.0;
	for (int i = 0; i < 8; i++) {
		glow += pow(max(0.0, 1.0 - distance(place.xz, candles[i].xy) / REACH), 1.5) * candles[i].z;
	}
	warm = mix(vec3(dark), GLOW, min(glow, 1.0));
	warm += COLD * pow(max(0.0, 1.0 - distance(place.xz, cold_light.xy) / COLD_REACH), 1.3) * cold_light.z;
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place, 1.0);
	vec4 low = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place.x, min(place.y, 0.03), place.z, 1.0);
	POSITION = vec4(clip.xy, low.z / low.w * clip.w, clip.w);
}

vec2 on_screen(vec3 seen, float size) {
	return seen.xy / -seen.z * size;
}

void fragment() {
	vec4 stone = texture(picture, UV);
	if (stone.a < 0.5) {
		discard;
	}
	if (place.y > FLOOR && place.z > hero_position.z + 0.3) {
		bool checker = mod(floor(FRAGCOORD.x) + floor(FRAGCOORD.y), 2.0) > 0.5;
		float size = abs(PROJECTION_MATRIX[1][1]) * 0.5 * VIEWPORT_SIZE.y;
		vec3 hero = (VIEW_MATRIX * vec4(hero_position + vec3(0.0, HERO_MIDDLE, 0.0), 1.0)).xyz;
		float away = distance(on_screen((VIEW_MATRIX * vec4(place, 1.0)).xyz, size), on_screen(hero, size));
		if (away < OPEN || (checker && away < see_through)) {
			discard;
		}
	}
	vec3 color = stone.rgb;
	if (color.r < color.b + 0.05) {  // only the stone, not the carpet
		float light = dot(color, vec3(0.3, 0.55, 0.15));
		color = mix(color, tint * light * 1.25, tint_part);
	}
	ALBEDO = lit(color * COLOR.rgb * warm * strength, place);
}
