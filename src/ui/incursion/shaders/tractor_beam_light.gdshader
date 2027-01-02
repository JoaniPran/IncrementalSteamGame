shader_type canvas_item;
render_mode blend_add;

uniform vec4 beam_color : source_color = vec4(0.35, 0.95, 0.65, 1.0);
uniform float intensity : hint_range(0.0, 2.0) = 1.0;
uniform float beam_anim_time = 0.0;
uniform float cone_edge_fade_end_t : hint_range(0.0, 1.0) = 0.04;
uniform float core_brightness : hint_range(0.0, 1.0) = 0.42;
uniform float streak_strength : hint_range(0.0, 0.5) = 0.14;

void fragment() {
	float radial = clamp(abs(UV.x - 0.5) * 2.0, 0.0, 1.0);
	float height_t = clamp(UV.y, 0.0, 1.0);

	// Soft lateral feathering (no hard polygon edge)
	float lateral_body = pow(clamp(1.0 - smoothstep(0.0, 1.0, radial), 0.0, 1.0), 1.35);

	// Brightest & densest under the UFO hatch (height_t = 1.0), dispersing softly toward ground
	float vertical_body = mix(0.18, 1.0, pow(height_t, 0.85));
	float bottom_soft = smoothstep(0.0, 0.14, height_t);

	// Soft lateral cone rim glow that fades smoothly to 0.0 before ground in Levels 3-5
	float rim_band = smoothstep(0.68, 0.90, radial) * (1.0 - smoothstep(0.90, 1.0, radial));
	float fade_hi = min(cone_edge_fade_end_t + 0.28, 1.0);
	float rim_height_fade = smoothstep(cone_edge_fade_end_t, fade_hi, height_t);
	float rim_glow = rim_band * rim_height_fade * 0.42;

	// Subtle ascending light streaks driven by pause-safe beam_anim_time
	float streak = 0.5 + 0.5 * sin((UV.x * 28.0) + sin((height_t * 6.0) - (beam_anim_time * 3.2)) * 0.8);
	float rising_wave = 0.5 + 0.5 * sin((height_t * 14.0) - (beam_anim_time * 4.5));
	float anim_mod = 1.0 + (streak * rising_wave * streak_strength);

	// Luminous pale core near hatch & center axis
	float core = pow(clamp(1.0 - radial, 0.0, 1.0), 2.4) * height_t;
	vec3 lit_rgb = mix(beam_color.rgb, vec3(0.94, 1.0, 0.98), core * core_brightness);

	float alpha = ((lateral_body * vertical_body * bottom_soft * 0.52) + rim_glow) * anim_mod * intensity;
	COLOR = vec4(lit_rgb, clamp(alpha, 0.0, 0.88));
}
