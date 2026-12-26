shader_type spatial;
render_mode cull_disabled, specular_disabled;
varying vec2 local_p;
uniform float impact = 7.14;
uniform float phase = 0.;
uniform vec3 deep : source_color = vec3(.255,.517,.56);
uniform vec3 edge : source_color = vec3(.44,.675,.688);
void vertex() { local_p = VERTEX.xz; }
void fragment() {
	vec2 p=local_p;
	float r=length(p);
	float angle=atan(p.y,p.x)-phase;
	float cell=mod(angle+.261799,.523599)-.261799;
	float pool=length(vec2(cos(cell)*r-impact,sin(cell)*r));
	float local=clamp(r/impact,0.,1.25);
	float edgeBand=smoothstep(1.085,1.26,local);
	float fine=1.-smoothstep(.037,.126,fwidth(pool));
	float ripple=sin(pool*18.5-TIME*4.03+.30*sin(4.1*p.y+TIME));
	float crest=smoothstep(.19,.91,ripple);
	float flake=sin(dot(p,vec2(4.59,6.74))+.71*TIME+1.18*ripple);
	float fleck=sin(dot(p,vec2(-8.21,4.05))-.936*TIME+flake*.66);
	float wash=.5+.5*flake*fleck;
	float foam=(.21+.52*crest+.19*wash)*(1.-smoothstep(.08,.98,pool))*fine;
	float caustic=fine*smoothstep(.831,.948,wash)*.175;
	float sky=1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	vec3 col=mix(deep*vec3(.76,.97,1.11),edge*vec3(.96,1.11,1.13),smoothstep(.32,1.058,local));
	col+=vec3(.031,.044,.064)*(wash+.73*sky);
	float mosaic=sin(p.x*5.+sin(p.y*2.-TIME))*cos(p.y*4.-TIME*.69+ripple*.11);
	col=mix(col,vec3(.113,.681,.742),.32)+vec3(.04,.056,.061)*mosaic*fine;
	col*=1.-.25*edgeBand;
	ALBEDO=mix(col,vec3(.89,.97,1.),clamp(caustic+foam,0.,1.));
	EMISSION=vec3(.019,.053,.071)*(.67+sky)+vec3(.185,.228,.225)*foam;
	ROUGHNESS=.58;
}
