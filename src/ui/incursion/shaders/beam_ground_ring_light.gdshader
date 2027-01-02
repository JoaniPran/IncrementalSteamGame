shader_type canvas_item;
render_mode blend_add;

uniform vec4 ring_color : source_color = vec4(0.45, 1.0, 0.72, 1.0);
uniform float intensity : hint_range(0.0, 2.0) = 1.0;
uniform float beam_anim_time = 0.0;
uniform float fill_alpha : hint_range(0.0, 1.0) = 0.20;
uniform float halo_alpha : hint_range(0.0, 1.0) = 0.56;
uniform float pulse_alpha : hint_range(0.0, 1.0) = 0.26;

void fragment() {
	float r = length((UV - vec2(0.5)) * 2.0);
	float inside_mask = 1.0 - smoothstep(0.96, 1.0, r);

	// Soft projected radial light fill (brighter under center, fading gently outward)
	float radial_fill = mix(0.35, 1.0, pow(clamp(1.0 - r, 0.0, 1.0), 1.3)) * fill_alpha;

	// Soft luminous perimeter halo + inner edge defining exact 1:1 capture boundary
	float perimeter_halo = smoothstep(0.76, 0.94, r) * (1.0 - smoothstep(0.94, 1.0, r)) * halo_alpha;
	float inner_edge = smoothstep(0.89, 0.95, r) * (1.0 - smoothstep(0.95, 1.0, r)) * 0.34;

	// Two soft inward-contracting suction pulses driven by pause-safe beam_anim_time
	float p0 = fract(beam_anim_time * 0.85);
	float p1 = fract((beam_anim_time * 0.85) + 0.5);
	float r0 = mix(0.96, 0.10, p0);
	float r1 = mix(0.96, 0.10, p1);
	float w0 = exp(-pow((r - r0) / 0.075, 2.0)) * sin(3.14159265 * p0);
	float w1 = exp(-pow((r - r1) / 0.075, 2.0)) * sin(3.14159265 * p1);
	float pulse_glow = (w0 + w1) * pulse_alpha;

	vec3 lit_rgb = mix(ring_color.rgb, vec3(0.94, 1.0, 0.98), clamp(((1.0 - r) * 0.35) + inner_edge, 0.0, 0.55));
	float alpha = (radial_fill + perimeter_halo + inner_edge + pulse_glow) * inside_mask * intensity;
	COLOR = vec4(lit_rgb, clamp(alpha, 0.0, 0.85));
}
