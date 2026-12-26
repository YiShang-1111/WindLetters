shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,unshaded;
varying vec4 jet;
varying vec3 wpos;
varying float slope;
uniform vec3 spray_light=vec3(1.);
uniform vec3 spray_sun=vec3(-.37,.83,-.41);

void vertex() {
	jet=INSTANCE_CUSTOM;
	float age=clamp(jet.x,0.,1.);
	float s=jet.y*6.283185;
	float u=UV.x;
	float v=UV.y;
	float scallop=0.84+.113*sin(u*25.+s)+.092*sin(u*52.-1.67*s)+.067*cos(u*83.+s);
	float skew=clamp(u+(.18*sin(s))*sin(3.14159*u),0.,1.);
	float arch=pow(max(.0,sin(3.14159*skew)),.67)*(.74+.26*u);
	arch*=.93+.075*sin(13.*u+s*1.7)+.095*cos(30.*u-s);
	float lift=pow(max(.0,sin(3.14159*pow(age,.58))),.82)*1.15;
	float curl=pow(v,1.75)*(.17+.31*age)*(.74+.26*sin(12.*u+s));
	float turn=sin(v*3.141593*.92)*(.20-.08*age);
	float x=u*(.63+.16*age)+curl+turn+v*.077*sin(s+9.*u);
	float y=v*arch*scallop*lift*(1.-.145*pow(v,5.)*(.52+.48*age));
	float z=u*u*.86+(.24+.15*sin(8.*u+s))*v*v+age*.32*v+.068*sin(18.*u+s+4.*age)*v;
	if(jet.w>.5){
		arch=pow(max(0.,sin(u*3.141593)),.85);
		x=u*(.75+.21*v)+.12*v*v;
		y=arch*v*(.84+.11*sin(17.*u+s)+.10*sin(28.*u-s));
		z=pow(u,1.22)*1.13+.10*v*v;
		lift=1.;
	}
	VERTEX=vec3(x,y,z);
	wpos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	slope=arch*lift;
}

float hash21(vec2 p) {
	vec3 h=fract(vec3(p.xyx)*.1031);
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float noise2(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),
		mix(hash21(i+vec2(0.,1.)),hash21(i+1.),f.x),f.y);
}

void fragment() {
	float u=UV.x;
	float v=UV.y;
	float t=jet.x;
	float phase=jet.y*6.283185;
	vec3 nor=normalize(cross(dFdx(wpos),dFdy(wpos)));
	vec3 sight=normalize(CAMERA_POSITION_WORLD-wpos);
	nor*=dot(nor,sight)<0. ? -1. : 1.;
	float edge=pow(1.-abs(dot(nor,sight)),2.1);
	float sunline=pow(max(0.,dot(nor,normalize(spray_sun+sight))),5.);
	vec2 waveUV = UV*vec2(61.,19.)+vec2(phase*7.,-2.2*t);
	float web=noise2(waveUV)*.64+.36*noise2(waveUV*1.94+7.);
	float coarse=noise2(UV*vec2(14.,6.)+vec2(phase*3.6,t));
	float streamer=pow(.5+.5*sin(u*(78.+phase*7.)+8.*v+phase+t*9.),2.);
	float rimLine=.91+.05*sin(u*43.+phase)+.03*sin(u*79.-3.*phase)-(1.-coarse)*.23;
	float rim=smoothstep(rimLine-.25,rimLine-.04,v)*(1.-smoothstep(rimLine,rimLine+.093,v));
	float height=smoothstep(.016,.20,slope);
	float life=jet.w>.5 ? .89 : smoothstep(.005,.084,t)*(1.-smoothstep(.66,1.,t));
	float ends=smoothstep(.006,.165,u)*(1.-smoothstep(.78,.992,u));
	float web_hole=smoothstep(.40,.59,web+.15*streamer);
	float tear=smoothstep(.42,.91,v)*smoothstep(.29,.90,t);
	float breakup=mix(smoothstep(.15,.52,web+.20*streamer-.13*v),web_hole,tear);
	float body=(.16+.24*edge+.23*web)*smoothstep(.018,.27,v);
	float foot=(1.-smoothstep(.026,.24,v))*(.15+.23*web)*smoothstep(.036,.16,u);
	if(jet.w>.5){foot*=1.44;}
	float mist=(.36+.22*edge+.26*streamer+.20*sunline)*rim*breakup;
	float foam=rim*smoothstep(.37,.74,web+.29*streamer);
	vec3 cold=vec3(.21,.53,.68);
	vec3 burst=vec3(.90,.98,.99);
	vec3 ink=mix(cold,burst,clamp(.23+.55*foam+.34*edge+.17*streamer+.17*sunline,0.,1.));
	ink*=spray_light;
	float veil=body*breakup*(1.-smoothstep(rimLine-.027,rimLine+.085,v))+mist+foot;
	ALBEDO=OUTPUT_IS_SRGB?ink:pow(ink,vec3(2.2));
	ALPHA=clamp(veil*life*ends*height*pow(jet.z,.54),0.,.89);
}
