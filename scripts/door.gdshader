shader_type spatial;
varying vec3 local;
void vertex() { local = VERTEX; }
void fragment() {
	if(abs(local.x)<2.1 && local.y<4.35) discard;
	ALBEDO = vec3(.58,.68,.74);
	METALLIC = .38;
	ROUGHNESS = .36;
}
