shader_type canvas_item;
// Clouds that close in from the edges and fly towards you, in game pixels and five flat colours. In a mine the same
// shader is the dark.

uniform vec2 pixels = vec2(216.0, 480.0);
uniform float part : hint_range(0.0, 1.0) = 0.0;  // 0: nothing, 1: everything is covered
uniform float seconds = 0.0;
uniform float shapes = 1.0;  // how much of them you see where it's thick
uniform vec3 edge : source_color;
uniform vec3 middle : source_color;
uniform vec3 deep : source_color;

float hash(vec2 at) {
	vec3 p = fract(vec3(at.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 rest = at - cell;
	rest = rest * rest * (3.0 - 2.0 * rest);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), rest.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), rest.x), rest.y);
}

// Three layers that each grow from far away to close by, one after the other: so it never stops coming.
float puffs(vec2 away) {
	float sum = 0.0;
	for (float layer = 0.0; layer < 3.0; layer += 1.0) {
		float turn = seconds * 0.45 + layer / 3.0;
		float near = fract(turn);
		vec2 at = away * mix(7.0, 2.2, near) + vec2(layer * 17.3 + floor(turn) * 5.7, layer * 9.1);
		sum += (noise(at) * 0.7 + noise(at * 2.3 + 4.0) * 0.3) * (1.0 - abs(near * 2.0 - 1.0));
	}
	return sum / 1.5;
}

void fragment() {
	vec2 at = floor(UV * pixels);
	vec2 away = (at + 0.5 - pixels * 0.5) / pixels.y;
	bool checker = mod(at.x + at.y, 2.0) > 0.5;
	float thick = puffs(away);
	float over = thick * 0.6 + min(1.0, length(away * vec2(1.25, 1.0)) * 1.75) * 0.4 - (1.0 - part * 1.1);
	if (over < 0.0 || (over < 0.025 && checker)) {
		discard;
	}
	vec3 color = over < 0.06 ? edge : over < 0.16 || (over < 0.19 && checker) ? middle : deep;
	if (over >= 0.19 && thick > 0.56) {
		color = thick < 0.58 && checker ? deep : mix(deep, middle, 0.45 * shapes);
	}
	COLOR = vec4(color, 1.0);
}
