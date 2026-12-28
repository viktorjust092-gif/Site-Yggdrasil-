void fragment() { float q = clamp(z, 0.0, 0.998) * 255.0; ALBEDO = vec3(floor(q) / 255.0, floor(fract(q) * 255.0) / 255.0, 0.0); }
