shader_type spatial;
render_mode unshaded, shadows_disabled;
// Water like Knoflook Idle's fishing lake: two gentle swells, darker further from the shore, glints, and
// a bridge's shadow. Worked out per art pixel, so it stays as chunky as the rest.

#include "res://assets/shaders/night.gdshaderinc"

uniform sampler2D depth_map : filter_linear, repeat_disable;  // red: distance from the shore, green: too deep to wade through, blue: water at all
uniform sampler2D bridge_map : filter_nearest, repeat_disable;  // red: a bridge above this square
uniform vec2 map_corner;  // the first square of both maps, in metres
uniform vec2 map_size;
uniform bool is_marsh = false;

const vec3 WATER = vec3(0.141, 0.624, 0.871);
const vec3 DEEP = vec3(0.055, 0.149, 0.259);
const vec3 CREST = vec3(0.839, 0.933, 0.988);
const vec3 TROUGH = vec3(0.039, 0.133, 0.251);
const vec3 GLINT = vec3(0.878, 0.941, 0.957);
const vec3 SHADOW = vec3(0.016, 0.039, 0.078);

// A marsh: you see the mud through shallow water, and nothing through deep water.
const vec3 MUD = vec3(0.275, 0.529, 0.545);
const vec3 MUD_DARK = vec3(0.235, 0.463, 0.494);
const vec3 MURKY = vec3(0.102, 0.110, 0.212);
const vec3 MURKY_EDGE = vec3(0.176, 0.286, 0.380);
const vec3 SHEEN = vec3(0.620, 0.863, 0.792);

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 pixel = floor(place.xz * 16.0);
	vec2 square = ((pixel + 0.5) / 16.0 - map_corner) / map_size;
	float time = mod(TIME, 3600.0);
	vec3 color = mix(WATER, DEEP, texture(depth_map, square).r * 0.45);

	float wave = sin(pixel.x * 0.055 + pixel.y * 0.035 + time * 1.25)
			+ sin(pixel.x * -0.03 + pixel.y * 0.07 + time * 0.85) * 0.7;
	if (wave > 0.45) {
		color = mix(color, CREST, min(0.3, (wave - 0.45) * 0.24));
	} else if (wave < -0.45) {
		color = mix(color, TROUGH, min(0.26, (-wave - 0.45) * 0.2));
	}
	vec2 spot = vec2(floor(pixel.x * 0.5), pixel.y);
	float moment = floor(time * 0.8 + fract(spot.y * 0.37) * 5.0);
	float spark = fract(sin(dot(spot, vec2(12.99, 78.23)) + moment * 3.7) * 4375.85);
	if (spark < 0.008) {
		color = GLINT;
	}
	// The light comes from behind, so a bridge's shadow falls a little towards you.
	if (texture(bridge_map, square - vec2(0.2, 0.7) / map_size).r > 0.5) {
		color = mix(color, SHADOW, 0.45);
	}
	if (is_marsh) {
		float ragged = sin(pixel.x * 0.9 + pixel.y * 0.3) * 0.08 + sin(pixel.y * 0.7 - pixel.x * 0.2) * 0.08;
		float deep = texture(depth_map, square).g + ragged;
		float blot = sin(pixel.x * 0.21 + sin(pixel.y * 0.17) * 2.0) + sin(pixel.y * 0.33 + sin(pixel.x * 0.11) * 2.0);
		color = deep > 0.62 ? MURKY : deep > 0.42 ? MURKY_EDGE : blot > 0.9 ? MUD_DARK : MUD;
		float shore = texture(depth_map, square).b + ragged * 0.6 + sin(time * 1.1 + pixel.x * 0.05) * 0.03;
		if (shore < 0.66 && deep < 0.42) {
			color = shore < 0.59 ? SHEEN : mix(MUD, SHEEN, 0.35);
		}
		if (wave > 1.25) {
			color = mix(color, SHEEN, deep > 0.42 ? 0.14 : 0.22);
		}
		if (spark < 0.0025) {
			color = SHEEN;
		}
		if (texture(bridge_map, square - vec2(0.1, 0.3) / map_size).r > 0.5) {
			color = mix(color, SHADOW, 0.45);
		}
	}
	ALBEDO = lit(color, place);
}
