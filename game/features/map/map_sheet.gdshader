shader_type canvas_item;
// The drawing of the world. Where it is see-through nobody has been yet: a fog lies there and drifts slowly.

uniform vec3 deep : source_color = vec3(0.13, 0.13, 0.22);
uniform vec3 middle : source_color = vec3(0.18, 0.18, 0.29);
uniform vec3 light : source_color = vec3(0.24, 0.25, 0.38);
uniform vec3 rim : source_color = vec3(0.45, 0.48, 0.64);

float luck(vec2 cell) {
	vec3 mixed = fract(vec3(cell.xyx) * 0.1031);
	mixed += dot(mixed, mixed.yzx + 33.33);
	return fract((mixed.x + mixed.y) * mixed.z);
}

float puffs(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = smoothstep(0.0, 1.0, fract(at));
	return mix(mix(luck(cell), luck(cell + vec2(1.0, 0.0)), part.x),
		mix(luck(cell + vec2(0.0, 1.0)), luck(cell + vec2(1.0, 1.0)), part.x), part.y);
}

void fragment() {
	vec4 drawn = texture(TEXTURE, UV);
	if (drawn.a < 0.5) {
		vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE);
		float thick = puffs((pixel + vec2(TIME * 1.6, 0.0)) / 13.0) * 0.65 + puffs((pixel - vec2(0.0, TIME * 1.1)) / 6.0) * 0.35;
		drawn.rgb = thick > 0.62 ? light : thick > 0.45 ? middle : deep;
		float seen = texture(TEXTURE, UV + vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a + texture(TEXTURE, UV - vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a
			+ texture(TEXTURE, UV + vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a + texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a;
		if (seen > 0.5) {
			drawn.rgb = rim;
		}
	}
	COLOR = vec4(drawn.rgb, 1.0);
}
