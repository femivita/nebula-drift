shader_type canvas_item;

uniform float time_scale : hint_range(0.0, 1.0) = 0.02;
uniform float star_density : hint_range(0.0, 2.0) = 1.0;
uniform float twinkle_speed : hint_range(0.0, 5.0) = 1.5;

// Pseudo-random
float rand(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * time_scale;
	
	// Parallax layers of stars
	vec3 color = vec3(0.0);
	
	// Layer 1: distant tiny stars
	vec2 uv1 = uv * 100.0 * star_density;
	float stars1 = step(0.997, rand(floor(uv1)));
	float twinkle1 = 0.5 + 0.5 * sin(t * twinkle_speed * 2.0 + rand(floor(uv1)) * 6.28);
	color += vec3(0.6, 0.7, 1.0) * stars1 * twinkle1 * 0.3;
	
	// Layer 2: medium stars
	vec2 uv2 = uv * 50.0 * star_density + vec2(0.5, 0.3);
	float stars2 = step(0.995, rand(floor(uv2)));
	float twinkle2 = 0.5 + 0.5 * sin(t * twinkle_speed * 1.5 + rand(floor(uv2)) * 6.28 + 1.0);
	color += vec3(1.0, 0.9, 0.7) * stars2 * twinkle2 * 0.5;
	
	// Layer 3: occasional bright stars
	vec2 uv3 = uv * 25.0 * star_density + vec2(0.2, 0.7);
	float stars3 = step(0.993, rand(floor(uv3)));
	float twinkle3 = 0.5 + 0.5 * sin(t * twinkle_speed + rand(floor(uv3)) * 6.28 + 2.0);
	color += vec3(1.0, 1.0, 1.0) * stars3 * twinkle3 * 0.8;
	
	COLOR = vec4(color, 1.0);
}
