shader_type canvas_item;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float cloth_hue_shift : hint_range(0.0, 1.0) = 0.0;
uniform float cloth_sat_mult : hint_range(0.0, 2.0) = 1.0;
uniform float skin_warm_shift : hint_range(-0.25, 0.25) = 0.0;
uniform float skin_val_mult : hint_range(0.5, 1.5) = 1.0;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.05) {
		discard;
	}
	vec3 col = tex.rgb;
	vec3 hsv = rgb2hsv(col);

	// Preserve dark pixel outlines and neutral whites/greys
	if (hsv.y > 0.14 && hsv.z > 0.16) {
		// Detect warm skin-tone hue range cleanly (hue ~0.01..0.11, medium saturation)
		bool is_skin = (hsv.x <= 0.11 || hsv.x >= 0.96) && (hsv.y >= 0.16 && hsv.y <= 0.62) && (hsv.z >= 0.30);
		if (is_skin) {
			hsv.x = fract(hsv.x + skin_warm_shift);
			hsv.z = clamp(hsv.z * skin_val_mult, 0.0, 1.0);
			col = hsv2rgb(hsv);
		} else {
			hsv.x = fract(hsv.x + cloth_hue_shift);
			hsv.y = clamp(hsv.y * cloth_sat_mult, 0.0, 1.0);
			col = hsv2rgb(hsv);
		}
	}

	vec3 final_rgb = mix(col, flash_color.rgb, clamp(flash_amount, 0.0, 1.0));
	COLOR = vec4(final_rgb, tex.a);
}
