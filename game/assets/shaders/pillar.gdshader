shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A pillar of light: shoots up, then gets thinner and fades. In whole pixels, like everything else.

uniform vec2 size = vec2(1.75, 9.0);
uniform float part = 0.0;  // 0 at the start, 1 at the end

const float PIXELS_PER_METRE = 16.0;
const vec3 GOLD = vec3(1.0, 0.86, 0.45);
const vec3 PALE = vec3(1.0, 0.97, 0.82);

void fragment() {
	vec2 pixel = floor(vec2(UV.x, 1.0 - UV.y) * size * PIXELS_PER_METRE) + 0.5;
	vec2 at = pixel / (size * PIXELS_PER_METRE);
	float top = min(1.0, part * 5.0);
	float half_width = 0.5 * (1.0 - part * part);
	float away = abs(at.x - 0.5);
	if (away > half_width || at.y > top) {
		discard;
	}
	bool is_core = away < half_width * 0.5;
	ALBEDO = is_core ? PALE : GOLD;
	ALPHA = (is_core ? 0.8 : 0.5) * (1.0 - at.y * at.y) * (1.0 - part * part);
}
