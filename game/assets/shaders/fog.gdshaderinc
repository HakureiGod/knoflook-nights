// The fog of the Nightmare: big square pixels in five flat colours, but it flows without steps.

const float FOG_SPEED = 0.55;

float fog_hash(vec2 at) {
	vec3 p = fract(vec3(at.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float fog_noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = at - cell;
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(fog_hash(cell), fog_hash(cell + vec2(1.0, 0.0)), part.x),
		mix(fog_hash(cell + vec2(0.0, 1.0)), fog_hash(cell + vec2(1.0, 1.0)), part.x), part.y);
}

// The order in which pixels change from one colour to the next, 0 to 1 (a Bayer pattern of 4 by 4).
float fog_order(vec2 cell) {
	vec2 a = mod(cell, 2.0);
	vec2 b = floor(mod(cell, 4.0) / 2.0);
	return (4.0 * mod(3.0 * a.y + 2.0 * a.x - 4.0 * a.x * a.y + 4.0, 4.0) + mod(3.0 * b.y + 2.0 * b.x - 4.0 * b.x * b.y + 4.0, 4.0)) / 16.0;
}

// at: the pixel in the picture. size: of the picture. pixel: how big the fog's own pixels are.
// anger: 0 is purple, 1 is red. Alpha 0: no fog here.
vec4 fog(vec2 at, vec2 size, float pixel, float seconds, float anger) {
	vec2 cell = floor(at / pixel);
	vec2 away = ((cell + 0.5) * pixel - size * 0.5) / (size * 0.5);
	float r = length(away);
	vec2 way = away / max(r, 0.001);
	float time = seconds * FOG_SPEED;
	// Two layers that drift outward and turn against each other.
	float swirl = fog_noise(way * 2.2 + vec2(time * 0.5, r * 2.0 - time)) * 0.6
		+ fog_noise(away * 4.5 - way * time * 1.3 + 17.0) * 0.4;
	float edge = 0.72 + 0.28 * swirl;
	float thick = (1.0 - r / edge) * 5.6 + (swirl - 0.5) * 1.6 * smoothstep(0.1, 0.5, r) + (fog_order(cell) - 0.5) * 0.9;
	if (thick < 0.35 || r > 0.99) {
		return vec4(0.0);
	}
	vec3 calm = vec3(0.165, 0.075, 0.330);
	vec3 angry = vec3(0.353, 0.078, 0.188);
	if (thick >= 4.0) {
		calm = vec3(0.820, 0.590, 1.0);
		angry = vec3(1.0, 0.561, 0.271);
	} else if (thick >= 3.0) {
		calm = vec3(0.620, 0.345, 0.890);
		angry = vec3(0.910, 0.349, 0.235);
	} else if (thick >= 2.0) {
		calm = vec3(0.440, 0.205, 0.720);
		angry = vec3(0.753, 0.188, 0.227);
	} else if (thick >= 1.0) {
		calm = vec3(0.290, 0.120, 0.520);
		angry = vec3(0.549, 0.110, 0.204);
	}
	vec3 color = mix(calm, angry, anger);
	return vec4(color, 1.0);
}

// The picture itself keeps only its face: dark pixels, and those that are a little see-through.
bool is_face(vec4 color) {
	return color.a >= 0.5 && (color.a < 0.9 || max(color.r, max(color.g, color.b)) < 0.3);
}
