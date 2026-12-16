shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float effect_strength : hint_range(0.0, 1.0) = 0.0;
uniform float flash_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint_color : source_color = vec4(0.76, 0.84, 1.0, 1.0);

void fragment() {
	vec4 col = texture(screen_texture, SCREEN_UV);
	float luma = dot(col.rgb, vec3(0.299, 0.587, 0.114));
	vec3 desat = vec3(luma) * tint_color.rgb;
	vec2 centered = SCREEN_UV - vec2(0.5);
	float vignette = clamp(dot(centered, centered) * 1.4, 0.0, 0.45);
	vec3 time_stop_rgb = mix(col.rgb, desat * (1.0 - vignette * 0.45), effect_strength);
	vec3 final_rgb = mix(time_stop_rgb, vec3(1.0, 0.96, 0.82), flash_strength);
	COLOR = vec4(final_rgb, clamp(max(effect_strength, flash_strength), 0.0, 1.0));
}
