shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A circle on the floor, in pixels, where someone is about to come up. INSTANCE_CUSTOM.x: how far it is, from 0 to 1.

const float PIXELS = 26.0;
const vec3 VIOLET = vec3(0.62, 0.32, 0.95);
const vec3 BRIGHT = vec3(0.93, 0.78, 1.0);

varying flat float part;

void vertex() {
	part = INSTANCE_CUSTOM.x;
}

void fragment() {
	vec2 at = (floor(UV * PIXELS) + 0.5) / PIXELS * 2.0 - 1.0;
	float away = length(at);
	float turn = atan(at.y, at.x) + part * 3.0;
	float grown = min(1.0, part * 3.5);
	float ring = step(abs(away - 0.86 * grown), 0.075);
	float runes = step(abs(away - 0.6 * grown), 0.1) * step(0.35, sin(turn * 5.0));
	float inside = step(away, 0.8 * grown) * smoothstep(0.45, 1.0, part);  // it fills up just before
	float seen = max(max(ring, runes), inside * 0.75);
	if (seen < 0.05) {
		discard;
	}
	ALBEDO = mix(VIOLET, BRIGHT, max(inside * part, runes * 0.6));
	ALPHA = seen * 0.9;
}
