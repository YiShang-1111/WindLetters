shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
uniform vec3 hue=vec3(.93,.89,.69);
uniform float power=0.;
uniform float time_phase=0.;
void fragment(){
	float t=UV.y;
	float crossline=abs(UV.x-.5)*2.;
	float opening=mix(.61,1.,smoothstep(.03,.91,t));
	float halo=exp(-3.2*pow(crossline/max(opening,.04),2.));
	float slivers=.77+.23*sin(22.*UV.x+3.4*t+time_phase);
	float ends=smoothstep(0.,.21,t)*(1.-smoothstep(.70,1.,t));
	ALBEDO=OUTPUT_IS_SRGB?hue:pow(hue,vec3(2.2));
	ALPHA=power*halo*ends*slivers*(1.-smoothstep(.63,1.,crossline));
}
