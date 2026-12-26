shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled;
void fragment() {
	vec2 p=(UV-.5)*vec2(4.82,8.15);
	float d=length(vec2(p.x,p.y*.426));
	float v=.5+.5*sin(20.*d-2.5*TIME+sin(p.y*2.+TIME)*.51);
	float s=.5+.5*sin(p.x*3.1+p.y*4.5-.69*TIME);
	float fade=smoothstep(.70,.96,d)*(1.-smoothstep(1.13,1.71,d));
	ALBEDO=vec3(.72,.88,.85);
	ALPHA=fade*pow(v,6.)*(.13+.25*s);
}
