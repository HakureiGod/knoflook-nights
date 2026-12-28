shader_type canvas_item;
render_mode blend_disabled;  // it is painted on a sheet of its own, and that one is laid over the world
// The sky and the mist at the horizon, in game pixels, for a camera that looks up or down. Every row and column
// is worked out from where the camera looks, so it moves exactly as the world below it does.

uniform vec2 pixels = vec2(216.0, 480.0);  // the size of the world's picture
uniform float focal = 400.0;  // game pixels
uniform float looks = 0.0;  // how far above the horizon the camera looks, in radians
uniform float camera_height = 19.7;  // metres
uniform vec3 top : source_color;
uniform vec3 middle : source_color;
uniform vec3 low : source_color;
uniform vec3 hills : source_color;

const float BAND = 0.036;  // radians
uniform float mist_from = 34.0;  // metres away
uniform float mist_full = 70.0;
const float MIST_STEPS = 9.0;

void fragment() {
	vec2 at = floor(UV * pixels);
	vec2 away = (at + 0.5 - pixels * 0.5) / focal;
	vec3 way = vec3(away.x, -away.y * cos(looks) + sin(looks), cos(looks) + away.y * sin(looks));
	float flat_part = length(way.xz);
	float up = atan(way.y, flat_part);
	bool checker = mod(at.x + at.y, 2.0) > 0.5;
	if (up > 0.0) {
		float band = up / BAND;
		float step_up = floor(band) + (fract(band) < 0.22 && checker ? -1.0 : 0.0);
		float high = max(0.0, step_up * BAND);
		vec3 color = mix(low, middle, smoothstep(0.0, 0.42, high));
		color = mix(color, top, smoothstep(0.3, 1.0, high));
		float side = atan(way.x, way.z);
		float far_hill = 0.040 + 0.014 * sin(side * 13.0 + 1.0) + 0.008 * sin(side * 31.0);
		float near_hill = 0.022 + 0.010 * sin(side * 17.0 + 4.0) + 0.005 * sin(side * 43.0 + 2.0);
		if (up < near_hill) {
			color = mix(low, hills, 0.62);
		} else if (up < far_hill) {
			color = mix(low, hills, 0.32);
		}
		COLOR = vec4(color, 1.0);
	} else {
		float metres = camera_height * flat_part / max(-way.y, 0.0001);
		float mist = smoothstep(mist_from, mist_full, metres) * MIST_STEPS;
		float steps = floor(mist) + (fract(mist) > 0.5 && checker ? 1.0 : 0.0);
		COLOR = vec4(mix(low, hills, 0.62 * smoothstep(mist_full * 0.8, mist_full * 3.0, metres)), min(1.0, steps / MIST_STEPS));
	}
}
