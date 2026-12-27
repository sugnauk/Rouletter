shader_type canvas_item;
// Between screens: twelve wedges, like a wheel's pockets, fan round and close over the old screen,
// and open again on the new one (scenes/ui/transition.gd). `cover` 0 = gone, 1 = all covered.
uniform float cover = 1.0;
uniform float dir = 1.0;      // 1 closing, -1 opening (it carries on round the same way)
uniform vec2 window = vec2(640.0, 360.0);

void fragment() {
	if (cover < 1.0) {
		vec2 p = floor(SCREEN_UV * window / 2.0) * 2.0 - window * 0.5;   // chunky, like the rest of the game
		float far = length(window) * 0.5;
		float d = length(p) / far;
		float a = fract(atan(p.y, p.x) / 6.2831853 * 12.0 + cover * dir * 0.8);
		a = dir > 0.0 ? a : 1.0 - a;
		// Each wedge sweeps shut, the rim a little before the hub.
		float edge = cover * 1.35 - (1.0 - d) * 0.35;
		float gap = edge - a;
		if (gap <= 0.0) {
			COLOR.a = 0.0;
		} else if (gap < 0.05 && cover > 0.02) {
			COLOR = vec4(0.95, 0.76, 0.31, COLOR.a);   // the brass fret between the pockets
		}
	}
}
