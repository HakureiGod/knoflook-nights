// The light of the world, the same for ground, water and sprites. Colours are used exactly as they are
// drawn: the Compatibility renderer shows an unshaded colour unchanged in a low-resolution viewport.

global uniform vec3 world_light;  // white by day, blue at night
global uniform vec3 hero_position;
global uniform float lantern;  // how strong the light round the hero is: 0 by day

const vec3 LANTERN_COLOR = vec3(1.0, 0.86, 0.62);
const float LANTERN_REACH = 5.5;

vec3 lit(vec3 color, vec3 place) {
	float near = 1.0 - smoothstep(0.8, LANTERN_REACH, distance(place.xz, hero_position.xz));
	return color * mix(world_light, LANTERN_COLOR, near * lantern);
}
