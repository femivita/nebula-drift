shader_type canvas_item;

uniform vec3 base_color : source_color = vec3(0.1, 0.05, 0.3);
uniform float seed_offset : hint_range(0.0, 100.0) = 0.0;
uniform float time_scale : hint_range(0.0, 1.0) = 0.05;

// Simplex-like 2D noise
vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	
	float a = hash2(i).x;
	float b = hash2(i + vec2(1.0, 0.0)).x;
	float c = hash2(i + vec2(0.0, 1.0)).x;
	float d = hash2(i + vec2(1.0, 1.0)).x;
	
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p, int octaves) {
	float value = 0.0;
	float amplitude = 0.5;
	float frequency = 1.0;
	
	for (int i = 0; i < octaves; i++) {
		value += amplitude * noise(p * frequency);
		amplitude *= 0.5;
		frequency *= 2.0;
	}
	return value;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = TIME * time_scale + seed_offset;
	
	// Domain warping for organic nebula shapes
	vec2 warp = vec2(
		fbm(uv * 2.0 + t * 0.1, 3),
		fbm(uv * 2.0 + vec2(5.2, 1.3) + t * 0.1, 3)
	);
	
	vec2 warped_uv = uv + warp * 0.3;
	
	// Layered nebula clouds
	float cloud1 = fbm(warped_uv * 1.5 + t * 0.05, 4);
	float cloud2 = fbm(warped_uv * 3.0 - t * 0.03, 4);
	float cloud3 = fbm(warped_uv * 5.0 + t * 0.02, 3);
	
	// Combine clouds
	float nebula = cloud1 * 0.5 + cloud2 * 0.3 + cloud3 * 0.2;
	nebula = smoothstep(0.2, 0.8, nebula);
	
	// Color variation based on density
	vec3 dark_color = base_color * 0.3;
	vec3 mid_color = base_color;
	vec3 bright_color = base_color * 2.0 + vec3(0.1, 0.05, 0.0);
	
	vec3 color = mix(dark_color, mid_color, cloud1);
	color = mix(color, bright_color, cloud3 * 0.5);
	
	// Add star-like dots
	float stars = step(0.99, noise(uv * 150.0 + seed_offset));
	color += vec3(stars * 0.8);
	
	// Vignette
	float vignette = 1.0 - length(uv - 0.5) * 0.8;
	color *= vignette;
	
	COLOR = vec4(color, 1.0);
}
