shader_type canvas_item;

const int MAX_LIGHTS = 16;
uniform int source_count = 0;
// Source node position for matching the engine light, then texture center.
uniform vec4 source_positions[MAX_LIGHTS];
// World radius on each axis, shadow softness, and opacity.
uniform vec4 source_properties[MAX_LIGHTS];
uniform float source_energies[MAX_LIGHTS];

uniform int caster_count = 0;
uniform sampler2D caster_atlas_a : filter_linear, repeat_disable;
uniform sampler2D caster_atlas_b : filter_linear, repeat_disable;
// Feet in world space, width of the animation cell, and feet row in the atlas cell.
uniform vec4 caster_poses[2];
// Top left of the atlas cell in pixels, cell width, and projection height in source pixels.
uniform vec4 caster_regions[2];

varying vec2 world_position;
varying flat vec3 canvas_to_world_x;
varying flat vec3 canvas_to_world_y;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	mat4 canvas_to_world = inverse(CANVAS_MATRIX);
	canvas_to_world_x = vec3(canvas_to_world[0][0], canvas_to_world[1][0], canvas_to_world[3][0]);
	canvas_to_world_y = vec3(canvas_to_world[0][1], canvas_to_world[1][1], canvas_to_world[3][1]);
}

float projected_occlusion(sampler2D atlas, vec4 pose, vec4 cell, vec2 source, vec4 properties, float energy) {
	vec2 away = pose.xy - source;
	float reach = length(away / properties.xy);
	float distance_to_light = length(away);
	if (reach >= 1.0 || distance_to_light < 0.1 || pose.z <= 0.0 || cell.w <= 0.0) {
		return 0.0;
	}

	float influence = clamp(sqrt(1.0 - reach) * energy / 2.5, 0.0, 1.0);
	influence *= smoothstep(0.0, 16.0, distance_to_light);
	float maximum_length = clamp(0.80 * min(properties.x, properties.y), 70.0, 320.0);
	float projection_length = mix(50.0, maximum_length, influence);
	float half_width = pose.z * mix(0.36, 0.54, influence);
	vec2 direction = away / distance_to_light;
	vec2 delta = world_position - pose.xy;
	float along = dot(delta, direction) / projection_length;
	float across = dot(delta, vec2(direction.y, -direction.x)) / half_width;
	if (along < -18.0 / cell.w || along > 1.0 || abs(across) > 0.85) {
		return 0.0;
	}

	vec2 pixel_size = 1.0 / vec2(textureSize(atlas, 0));
	vec2 uv = (cell.xy + vec2(cell.z * 0.5 * (across + 1.0), pose.w - along * cell.w)) * pixel_size;
	float definition = smoothstep(0.04, 0.72, along);
	float softness = clamp(1.0 + properties.z * 0.10, 1.0, 1.7);
	vec2 spacing = pixel_size * mix(vec2(4.8, 4.0), vec2(1.20, 1.45), definition) * softness;
	float coverage = 0.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			float weight = float((3 - abs(x)) * (3 - abs(y)));
			coverage += weight * texture(atlas, uv + vec2(float(x), float(y)) * spacing).a;
		}
	}

	float base = mix(0.72, 1.0, smoothstep(0.0, 0.30, along));
	float tip = 1.0 - 0.26 * smoothstep(0.66, 1.0, along);
	float opacity = min(4.0 * properties.w, 0.97) * smoothstep(0.0, 0.36, influence);
	return clamp(opacity * coverage * base * tip / 81.0, 0.0, 1.0);
}

void light() {
	float visibility = 1.0;
	if (!LIGHT_IS_DIRECTIONAL && caster_count > 0) {
		vec3 canvas_position = vec3(LIGHT_POSITION.xy, 1.0);
		vec2 light_origin = vec2(dot(canvas_to_world_x, canvas_position), dot(canvas_to_world_y, canvas_position));
		int source_index = -1;
		float best_match = 1e10;
		for (int i = 0; i < source_count; i++) {
			float origin_difference = distance(light_origin, source_positions[i].xy);
			if (origin_difference <= 1.0) {
				// Coincident lights can have different radii and flicker independently.
				float match_score = origin_difference + abs(LIGHT_ENERGY - source_energies[i]);
				if (match_score < best_match) {
					best_match = match_score;
					source_index = i;
				}
			}
		}
		if (source_index >= 0) {
			vec2 center = source_positions[source_index].zw;
			vec4 properties = source_properties[source_index];
			float first = projected_occlusion(caster_atlas_a, caster_poses[0], caster_regions[0], center, properties, LIGHT_ENERGY);
			visibility *= 1.0 - first;
			if (caster_count > 1) {
				float second = projected_occlusion(caster_atlas_b, caster_poses[1], caster_regions[1], center, properties, LIGHT_ENERGY);
				visibility *= 1.0 - second;
			}
		}
	}
	// Change only this light's weight in Godot's Mix blend. Ambient and other lights remain available.
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY, LIGHT_COLOR.a * visibility);
}
