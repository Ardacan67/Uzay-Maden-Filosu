shader_type spatial;
render_mode cull_disabled, blend_mix, unshaded;
varying vec3 local;
void vertex() { local = VERTEX; }
void fragment() {
	float rim = pow(1.0-abs(dot(NORMAL,VIEW)),2.0);
	float streak = smoothstep(.91,1.,sin(27.*(local.x+local.z)-17.*local.y));
	ALBEDO = mix(vec3(.08,.41,.59),vec3(.64,.89,1.),rim+streak*.25);
	ALPHA = .21+.33*rim+.05*streak;
}
