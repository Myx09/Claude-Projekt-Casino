shader_type canvas_item;
// Lauflicht: alle Gluehbirnen werden einmal gezeichnet, das Blinken berechnet die GPU aus TIME.
uniform float speed = 3.0;
uniform float spacing = 0.06;
uniform float min_glow = 0.3;

varying vec2 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float phase = sin(TIME * speed - (wpos.x + wpos.y) * spacing);
	float on = smoothstep(-0.3, 0.5, phase);
	COLOR.rgb = mix(COLOR.rgb * min_glow, COLOR.rgb * 1.35, on);
}
