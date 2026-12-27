shader_type canvas_item;
// The room behind play: a great slow wheel of light, seen through smoke. Spokes of colour turn
// one way while the smoke that bends them drifts the other, in chunky pixels and flat bands.
uniform vec4 deep : source_color = vec4(0.09, 0.06, 0.16, 1.0);
uniform vec4 mid : source_color = vec4(0.20, 0.13, 0.34, 1.0);
uniform vec4 high : source_color = vec4(0.34, 0.20, 0.50, 1.0);
uniform vec2 size = vec2(640.0, 360.0);
uniform float t = 0.0;
uniform float cell = 2.0;      // canvas units a pixel of the pattern covers
uniform vec2 heart = vec2(0.5, 0.52);
varying vec2 at;

void vertex() {
	at = UV * size;
}

void fragment() {
	vec2 p = floor(at / cell) * cell;
	vec2 q = (p - size * heart) / max(size.x, size.y) * 2.0;
	float r = length(q);
	// Smoke: a few rounds of folding.
	vec2 s = q * 2.6 + vec2(t * 0.035, -t * 0.028);
	for (int i = 1; i < 5; i++) {
		float k = float(i);
		s += vec2(sin(s.y * 1.3 + t * 0.09 * k + 1.7 * k), cos(s.x * 1.2 - t * 0.07 * k + 0.9 * k)) * 0.55;
	}
	float smoke = 0.5 + 0.25 * (sin(s.x * 1.4) + cos(s.y * 1.5));
	// The wheel: spokes that lean as they run out, bent by the smoke.
	float a = atan(q.y, q.x) + r * 1.5 - t * 0.045 + (smoke - 0.5) * 0.9;
	float spoke = 0.5 + 0.5 * sin(a * 9.0);
	float v = mix(smoke, spoke, 0.34) - r * 0.24;
	// Flat bands with a checker between them, like dithered paint.
	float chk = mod(floor(at.x / cell) + floor(at.y / cell), 2.0) * 0.5;
	float b = floor(clamp(v, 0.0, 0.999) * 7.0 + chk * 0.55) / 7.0;
	vec3 c = b < 0.5 ? mix(deep.rgb, mid.rgb, b * 2.0) : mix(mid.rgb, high.rgb, (b - 0.5) * 2.0);
	COLOR = vec4(c * (1.0 - 0.45 * smoothstep(0.55, 1.35, r)), 1.0);
}
