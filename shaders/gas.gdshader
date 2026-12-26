shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;

uniform float level : hint_range(0.0, 1.0) = 0.5;
uniform float feed : hint_range(0.0, 1.0) = 0.0;
uniform float pump : hint_range(0.0, 1.0) = 0.0;
uniform float radius = 1.0;
uniform float height = 2.5;
uniform vec3 thin_color : source_color = vec3(0.45, 0.85, 0.55);
uniform vec3 thick_color : source_color = vec3(0.10, 0.42, 0.26);

const int STEPS = 32;
varying vec3 local_pos;
varying vec3 local_cam;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float density(vec3 p, out float swirl) {
	float t = TIME;
	float y = p.y / height + 0.5;
	vec3 q = p * 2.1 + vec3(t * 0.07, -t * (0.10 + feed * 0.5 - pump * 0.45), t * 0.05);
	float n = noise(q) * 0.62 + noise(q * 2.3 + 4.0) * 0.38;
	swirl = n;
	float top = level * 1.25;
	float d = 1.0 - smoothstep(top - 0.34, top, y + (n - 0.5) * 0.42);
	d *= step(0.0005, level);
	d *= smoothstep(0.24, 0.78, n + level * 0.32) * (0.5 + level * 0.9);
	// струя из форсунки
	float w = 0.07 + y * 0.26;
	float jet = exp(-dot(p.xz, p.xz) / (w * w)) * (1.0 - smoothstep(0.05, 0.95, y));
	d += jet * feed * (0.6 + 1.5 * noise(vec3(p.x * 5.0, p.y * 4.0 - t * 6.5, p.z * 5.0)));
	return d * (1.0 - smoothstep(radius * 0.86, radius, length(p.xz)));
}

void vertex() {
	local_pos = VERTEX;
	local_cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 dir = normalize(local_pos - local_cam);
	float a = max(dot(dir.xz, dir.xz), 1e-5);
	float b = dot(local_cam.xz, dir.xz);
	float c = dot(local_cam.xz, local_cam.xz) - radius * radius;
	float start = (-b - sqrt(max(b * b - a * c, 0.0))) / a;
	if (abs(dir.y) > 1e-5) {
		start = max(start, min((-height * 0.5 - local_cam.y) / dir.y, (height * 0.5 - local_cam.y) / dir.y));
	}
	start = max(start, 0.0);
	float stop = length(local_pos - local_cam);
	float size = max(stop - start, 0.0) / float(STEPS);
	float along = start + size * fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float through = 1.0;
	vec3 light = vec3(0.0);
	for (int i = 0; i < STEPS; i++) {
		vec3 p = local_cam + dir * along;
		float swirl;
		float d = density(p, swirl) * size * 2.2;
		if (d > 0.0005) {
			float glow = 0.55 + 0.75 * smoothstep(-0.5, 0.5, p.y / height);
			float part = 1.0 - exp(-d);
			light += through * part * mix(thick_color, thin_color, smoothstep(0.30, 0.72, swirl)) * glow;
			through *= 1.0 - part;
		}
		along += size;
	}
	ALPHA = clamp(1.0 - through, 0.0, 1.0);
	ALBEDO = light / max(ALPHA, 0.001);
}
