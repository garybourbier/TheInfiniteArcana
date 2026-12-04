shader_type canvas_item;

uniform float time;
uniform vec2 resolution;

void fragment() {
	vec2 uv = UV;
	
	// Simple glowing effect for legal cards
	float glow = smoothstep(0.0, 0.5, sin(time * 2.0) * 0.5 + 0.5);
	
	COLOR = vec4(0.0, 1.0, 0.0, glow * 0.3); // Green glow
}