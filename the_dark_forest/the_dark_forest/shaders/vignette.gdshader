shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.65;
uniform float danger : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float d = dot(uv, uv) * 2.2;
	float v = smoothstep(0.12, 0.95, d);
	vec3 col = mix(vec3(0.0), vec3(0.28, 0.0, 0.0), danger);
	float grain = fract(sin(dot(UV * 900.0 + TIME, vec2(12.9898, 78.233))) * 43758.5453);
	COLOR = vec4(col, clamp(v * (intensity + danger * 0.45) + grain * 0.02, 0.0, 1.0));
}
