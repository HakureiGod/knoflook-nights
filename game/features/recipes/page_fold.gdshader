shader_type spatial;
render_mode unshaded, cull_disabled;
// A sheet of paper that turns around the fold of a book. Its free edge goes first and the rest bends after it.
// The same sheet, pressed flat, is its own shadow.

uniform sampler2D front : source_color, filter_nearest;
uniform vec2 sheet;  // how large, with the margin
uniform float margin;  // the part left of the fold
uniform float turn = 0.0;  // 0 flat on the right, 1 flat on the left
uniform float lean = 0.6;  // which corner goes first: -1 the top one, 1 the bottom one
uniform float stiff = 0.0;  // 1 doesn't bend: the cover
uniform bool is_shadow = false;
uniform bool is_cover = false;
uniform vec3 paper : source_color;
uniform vec3 leather : source_color;
uniform vec3 shade : source_color;

const float LIGHTS = 7.0;  // only this many shades
const vec3 warm = vec3(0.42, 0.2, 0.08);  // what the dark side keeps, by the light of a fire

varying float angle;
varying vec2 lies;  // on the sheet
varying float falls;  // where the shadow is

void vertex() {
	lies = UV * sheet;
	float along = lies.x - margin;
	float wide = sheet.x - margin;
	float begun = turn * (0.6 + 0.4 * turn);  // past the middle most of it is outside the screen
	float here = clamp(begun + lean * (UV.y - 0.5) * 0.22 * sin(begun * PI), 0.0, 1.0);
	float edge = PI * smoothstep(0.0, 0.86, here);
	float fold = PI * smoothstep(0.2, 1.0, here);
	float middle = (edge + fold) / 2.0;
	edge = mix(edge, middle, stiff);
	fold = mix(fold, middle, stiff);
	float bend = (edge - fold) / wide;
	vec2 at = vec2(along, 0.0);
	angle = 0.0;
	if (along > 0.0) {
		angle = fold + bend * along;
		if (abs(bend) < 0.00001) {
			at = along * vec2(cos(fold), sin(fold));
		} else {
			at = vec2(sin(angle) - sin(fold), cos(fold) - cos(angle)) / bend;
		}
	}
	if (is_shadow) {
		at = vec2(at.x + at.y * 0.3, 0.5);
	} else {
		at.y += 1.0;
	}
	falls = at.x;
	VERTEX.x = at.x;
	VERTEX.z = at.y;
}

void fragment() {
	vec2 pixel = floor(FRAGCOORD.xy);
	if (is_shadow) {
		if (mod(pixel.x + pixel.y, 2.0) > 0.5 || falls > sheet.x) {
			discard;
		}
		ALBEDO = shade;
	} else {
		vec4 colour = texture(front, UV);
		if (colour.a < 0.5) {
			discard;
		}
		float light = 0.5 + 0.5 * abs(cos(angle));
		if (!FRONT_FACING) {
			vec2 inside = min(lies, sheet - lies);
			bool is_edge = is_cover && min(inside.x, inside.y) < margin;
			colour.rgb = is_edge ? leather : paper;
			light -= 0.06;
		} else {
			light += 0.1 * sin(angle) * step(angle, 1.2);  // it catches the fire before it turns away
		}
		// two shades next to each other mix in a checkerboard
		float steps = light * LIGHTS + (mod(pixel.x + pixel.y, 2.0) - 0.5) * 0.5;
		float bright = min(1.0, round(steps) / LIGHTS);
		ALBEDO = colour.rgb * mix(warm, vec3(1.0), bright);
	}
}
