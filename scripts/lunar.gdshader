shader_type spatial;
render_mode unshaded;
uniform sampler2D moon_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform bool lunar = true;
void fragment(){
	vec2 step_uv = 1.0 / vec2(textureSize(relief, 0));
	vec2 u = vec2(step_uv.x,0.0);
	vec2 v = vec2(0.0,step_uv.y);
	float dx = texture(relief,UV+u).r - texture(relief,UV-u).r;
	float dy = texture(relief,UV+v).r - texture(relief,UV-v).r;
	vec3 n = normalize(NORMAL - 4.2*(TANGENT*dx + BINORMAL*dy));
	if (!lunar) { n = normalize(NORMAL); }
	float sun = dot(n,normalize(vec3(-0.77,0.52,0.54)));
	float edge = pow(1.0-max(NORMAL.z,0.0),3.0);
	vec3 soil = texture(moon_map,UV).rgb;
	if (lunar) soil = mix(vec3(dot(soil,vec3(.3,.6,.1))),soil,.46);
	vec3 light = vec3(.075,.11,.19)+vec3(1.2,1.18,1.15)*smoothstep(-.075,.11,sun)*pow(max(0.0,sun),.53);
	ALBEDO = soil*light+edge*vec3(.08,.14,.24);
}
