shader_type canvas_item;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float overcharge_amount : hint_range(0.0, 1.0) = 0.0;
uniform float pulse_time = 0.0;
uniform vec4 aura_color : source_color = vec4(1.0, 0.92, 0.35, 1.0);

void fragment() {
	vec4 base_color = texture(TEXTURE, UV) * COLOR;
	vec3 rgb = base_color.rgb;
	float out_alpha = base_color.a;

	if (overcharge_amount > 0.001) {
		vec2 px = TEXTURE_PIXEL_SIZE * 2.0;
		float neighbor_a = max(
			max(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
			max(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a)
		);
		float inner_min = min(
			min(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
			min(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a)
		);
		float pulse = 0.65 + 0.35 * sin(pulse_time * 7.5);
		float outer_glow = clamp(neighbor_a - base_color.a, 0.0, 1.0) * overcharge_amount;
		float inner_rim = step(0.1, base_color.a) * (1.0 - step(0.5, inner_min)) * overcharge_amount;
		vec3 rim_color = aura_color.rgb;

		rgb = mix(rgb, rim_color, clamp(inner_rim * 0.55 * pulse + 0.10 * pulse * overcharge_amount, 0.0, 1.0));
		rgb += rim_color * (outer_glow * 1.15 * pulse);
		out_alpha = clamp(out_alpha + outer_glow * 0.85 * pulse, 0.0, 1.0);
	}

	rgb = mix(rgb, flash_color.rgb, flash_amount);
	COLOR = vec4(rgb, out_alpha);
}
