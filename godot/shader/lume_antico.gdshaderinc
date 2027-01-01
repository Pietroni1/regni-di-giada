// Le luci che erano al neon, portate nello stile antico: il ciano e il menta sono il lume del legno marcio, il viola è brace; quelle calde restano fuoco.
float fredda(vec3 c) {          // 0 = è già una luce calda
	float m = max(c.r, max(c.g, c.b));
	return m < 0.001 ? 0.0 : smoothstep(0.02, 0.35, max(c.g - c.r * 0.92, c.b - c.r * 0.80) / m);
}

vec3 lume_antico(vec3 c) {
	float m = max(c.r, max(c.g, c.b));
	if (m < 0.001) return c;
	vec3 u = c / m;
	float viola = smoothstep(-0.12, 0.10, u.r - u.g) * smoothstep(0.25, 0.60, u.b), freddo = smoothstep(0.05, 0.45, max(u.g, u.b) - u.r) * (1.0 - viola);
	u = mix(u, vec3(0.34, 0.40, 0.17), freddo);
	return mix(u, vec3(0.78, 0.20, 0.045), viola) * min(m, 1.0);
}
