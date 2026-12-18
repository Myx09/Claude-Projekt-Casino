shader_type canvas_item;
// Marmorfliesen fuer Laufwege: Schachbrett mit feiner Maserung und Goldfugen.
uniform vec4 light : source_color = vec4(0.93, 0.90, 0.84, 1.0);
uniform vec4 dark : source_color = vec4(0.80, 0.76, 0.70, 1.0);
uniform vec4 grout : source_color = vec4(0.72, 0.56, 0.25, 1.0);
uniform float tile = 64.0;

varying vec2 wpos;

void vertex() {
	wpos = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = wpos / tile;
	vec2 id = floor(p);
	vec2 f = fract(p);
	float checker = mod(id.x + id.y, 2.0);
	vec3 col = mix(light.rgb, dark.rgb, checker);
	float vein = sin((p.x * 3.0 + p.y * 1.7) + sin(p.y * 2.3 + hash(id) * 6.0) * 1.5);
	col -= vec3(0.05) * smoothstep(0.92, 1.0, vein);
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float aa = fwidth(edge) * 1.5;
	col = mix(grout.rgb, col, smoothstep(0.012, 0.012 + aa, edge));
	COLOR = vec4(col, 1.0);
}
