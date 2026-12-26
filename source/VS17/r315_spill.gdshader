shader_type spatial;
render_mode cull_disabled, blend_mix, specular_disabled;
// Split and rejoin two silver strands inside each existing strip. No extra
// translucent shell, depth copy, environment reflection pass or particle node.
void fragment() {
	float t=UV.y;
	float wobble=.036*sin(t*28.-TIME*4.14);
	float x=UV.x-.5+wobble*(.75+.25*t);
	float body=1.-smoothstep(.36,.487,abs(x));
	float glint=.5+.5*sin(t*34.-TIME*6.14+1.1*sin(x*12.+t*3.));
	float filament=1.-smoothstep(.033,.117,abs(abs(x+wobble)-.221));
	float mist=smoothstep(.70,.974,t);
	float droplet=smoothstep(.69,.99,sin(66.*t-11.*TIME+21.*x))*mist;
	float sparkle=clamp(.51*glint+.19*mist+.32*filament+.21*droplet,0.,1.);
	ALBEDO=mix(vec3(.228,.694,.824),vec3(.906,.997,1.),sparkle);
	EMISSION=vec3(.092,.135,.154)*(.81+1.19*sparkle);
	ALPHA=body*(.596+.263*glint+.11*filament)*(1.-smoothstep(.972,1.,t));
	ROUGHNESS=.52;
}
