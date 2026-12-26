shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

// The high north-west gale is a tilted, finite weather system, not a screen
// overlay. Looking through its axis reveals the actual sky and terrain.
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler3D field : repeat_enable, filter_linear;
uniform sampler3D billows : repeat_enable, filter_linear;
uniform int steps : hint_range(8,36)=26;
uniform vec3 low_corner=vec3(-1113.,176.,-1025.);
uniform vec3 high_corner=vec3(-477.,658.,-345.);
uniform vec4 high_light : source_color=vec4(.998,.99,.94,1.);
uniform vec4 deep_light : source_color=vec4(.39,.53,.705,1.);
uniform vec3 sunward=vec3(-.58,.69,.44);
uniform float wind_time=0.;
uniform float spread=1.;
varying vec3 exit_point;

void vertex(){
	exit_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

// The eye leans away from the harbour. U = horizon, V = apparent up and
// W = through the eye. The open centre can be reached below the flight cap.
const vec3 CENTRE=vec3(-795.,338.,-685.);
const vec3 U=vec3(.6,0.,-.8);
const vec3 V=vec3(.448,.82849261,.336);
const vec3 W=vec3(-.66279409,.56,-.49709557);
vec3 local_gale(vec3 v){
	return vec3(dot(v,U),dot(v,V),dot(v,W));
}
vec2 turn(vec2 v,float a){
	vec2 unit=vec2(cos(a),sin(a));
	return vec2(dot(v,vec2(unit.x,-unit.y)),dot(v,unit.yx));
}

// Warm air boils up from the horizon before it is drawn into the high curl.
// These seven offset updrafts are scaffolding for the cellular density field.
// Their tops stay uneven in both quality modes, even far from the viewer.
float inlet(vec3 q,vec3 centre,vec3 h){
	vec3 a=(q-centre)/h;
	return dot(a,a);
}
float towers(vec3 p,float altitude,float n,float lump,float high,float wind){
	if (altitude>378.||p.y>7.||abs(p.x)>281.){return 0.;}
	vec3 q=vec3(p.x,altitude,p.z);
	float a=inlet(q,vec3(-209.,226.,-7.),vec3(62.,75.,45.));
	a=min(a,inlet(q,vec3(-146.,230.,-13.),vec3(54.,82.,49.)));
	a=min(a,inlet(q,vec3(-78.,212.,14.),vec3(75.,47.,43.)));
	a=min(a,inlet(q,vec3(-13.,222.,-15.),vec3(43.,51.,39.)));
	a=min(a,inlet(q,vec3(58.,219.,-7.),vec3(58.,74.,47.)));
	a=min(a,inlet(q,vec3(139.,238.,12.),vec3(73.,86.,49.)));
	a=min(a,inlet(q,vec3(202.,260.,11.),vec3(61.,83.,47.)));
	if(a>1.6){return 0.;}
	float cap=1.-texture(billows,vec3(p.x*.007-wind*.13,altitude*.0068,p.z*.0065)+.064*(n-.5)).r;
	float bubbles=.55*cap+.21*lump+.14*n+.10*high;
	float height=altitude+57.*(n-.5)+21.*(lump-.5)+11.*(cap-.5);
	float billow_top=1.-smoothstep(-48.,7.,p.y);
	billow_top*=1.-smoothstep(342.,378.,altitude);
	billow_top*=1.-smoothstep(257.,281.,abs(p.x));
	float base=smoothstep(190.,219.,height)*billow_top;
	return base*smoothstep(.25,.503,bubbles-.34*a)*(1.-smoothstep(1.36,1.60,a));
}

float vapour(vec3 p,float footprint){
	float r=length(p.xy);
	float altitude=CENTRE.y+V.y*p.y+W.y*p.z;
	if(r<70.||r>306.||altitude<183.||abs(p.z)>83.){return 0.;}
	vec2 radial=p.xy/r;
	float lower=1.-smoothstep(-.92,-.14,radial.y);
	float t=wind_time*.0067;
	float inner=1.-smoothstep(115.,205.,r);
	float shear=(r-143.)*.0109;
	vec2 sweep=turn(radial,shear-t);
	float channels=sweep.x*(1.-2.*sweep.y*sweep.y)+sweep.y*.37;
	float corrugation=radial.x*radial.y;
	float belt=r+14.*channels+11.*corrugation-.20*p.z;
	float w=1.-smoothstep(219.,298.,belt);
	w*=smoothstep(84.,143.,belt+14.*channels);
	float envelope=smoothstep(183.,201.,altitude)*smoothstep(70.,105.,r)*(1.-smoothstep(268.,306.,r));
	envelope*=1.-smoothstep(63.,83.,abs(p.z));
	if(envelope<.001){return 0.;}
	float layer=p.z+18.*channels-17.*corrugation;
	float e=abs(layer)/(38.+9.*lower+6.*channels);
	if(e>1.54&&p.y>7.){return 0.;}
	vec2 wind=turn(p.xy,shear*(.52+.19*inner)-t);
	float n=texture(field,vec3(wind*.0051,p.z*.0066)).r;
	vec3 mass=vec3(wind*.0059,p.z*.0061)+.32+.078*(n-.5);
	float lobe=1.-texture(billows,mass).r;
	float strands=texture(field,vec3(sweep*.62,r*.011-p.z*.0014-t*.046)).r;
	float grain=.5;
	if(steps>12){
		grain=texture(field,vec3(wind*.029,layer*.016)+.084*(lobe-.5)).r;
	}
	float fluff=.46*lobe+.38*n+.16*grain;
	float filaments=.63*strands+.18*n+.19*grain;
	float seam=smoothstep(-.53,.18,radial.y);
	float puff=mix(fluff,filaments,.37*inner+.20*seam);
	float ridge=(belt-178.)/(123.+17.*lower);
	float base=puff-.433+.075*lower+.077*channels-.248*ridge*ridge-.246*e*e;
	float blur=.046+footprint*.096;
	float core=smoothstep(-blur,.118+blur,base);
	float ribbon=filaments-.49+.039*channels-.146*e*e-.057*ridge*ridge;
	float haze=smoothstep(-blur,.132+blur,ribbon)*(.31+.17*inner);
	float veil=(core+(1.-core)*haze)*w*(1.-smoothstep(1.05,1.53,e));
	veil*=smoothstep(188.,225.,altitude+60.*(n-.5)+22.*(grain-.5));
	float boiling=towers(p,altitude,n,lobe,grain,t);
	return max(veil,boiling)*envelope;
}

void fragment(){
	vec3 camera=CAMERA_POSITION_WORLD;
	vec3 ray=normalize(exit_point-camera);
	vec3 o=local_gale(camera-CENTRE);
	vec3 d=local_gale(ray);
	// Clip to the aerodynamic layer and the outer cylinder before sampling.
	// This matters near the island, where the camera is inside the large AABB.
	float inv=(d.z<0.?-1.:1.)/max(abs(d.z),.00001);
	vec2 slab=(vec2(-84.,84.)-o.z)*inv;
	float enter=max(0.,min(slab.x,slab.y));
	float leave=min(length(exit_point-camera),max(slab.x,slab.y));
	float qa=max(.0000001,dot(d.xy,d.xy));
	float qb=dot(o.xy,d.xy);
	float qc=dot(o.xy,o.xy)-308.*308.;
	float h=qb*qb-qa*qc;
	if(h<0.||leave<=enter){discard;}
	h=sqrt(h);
	enter=max(enter,(-qb-h)/qa);
	leave=min(leave,(-qb+h)/qa);
	if(leave<=enter){discard;}
	float raw=textureLod(scene_depth,SCREEN_UV,0.).r;
	if(raw>.0000007){
		vec3 device=vec3(SCREEN_UV*2.-1.,OUTPUT_IS_SRGB?raw*2.-1.:raw);
		vec4 eye=INV_PROJECTION_MATRIX*vec4(device,1.);
		leave=min(leave,length(eye.xyz/max(.000001,eye.w))-.15);
	}
	if(leave<=enter){discard;}
	if(max(length(o.xy+d.xy*enter),length(o.xy+d.xy*leave))<67.){discard;}
	float stride=(leave-enter)/float(steps);
	float wide=smoothstep(6.,26.,stride);
	float jitter=fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))))-.5;
	float s=enter+stride*(.5+jitter*(.041+.105*wide));
	vec3 sun=local_gale(normalize(sunward));
	float shine=pow(max(0.,dot(sun,d)),8.);
	float fade=1.;
	vec3 light=vec3(0.);
	for(int i=0;i<36;i++){
		if(i>=steps||s>leave||fade<.023){break;}
		float waver=.171*sin(float(i)*2.395+dot(d.xy,vec2(44.,-51.)));
		vec3 p=o+d*(s+stride*waver);
		float density=vapour(p,wide);
		if(density>.003){
			float other=vapour(p+sun*10.1,wide);
			float fill=1.-smoothstep(.016,.66,other);
			float lower=1.-smoothstep(-158.,-42.,p.y);
			float flank=1.-smoothstep(-20.,54.,p.z);
			float silver=(1.-density)*fill;
			float up=smoothstep(192.,300.,338.+p.y*V.y+p.z*W.y);
			float exposure=.024+.67*fill+.096*flank+.17*lower+.29*max(0.,density-other);
			exposure+=lower*.17*up+.10*(1.-density)*(1.-other);
			vec3 shade=deep_light.rgb*vec3(.62,.75,.88);
			vec3 colour=mix(shade,high_light.rgb,clamp(exposure,0.,1.));
			colour+=high_light.rgb*silver*(.18+.105*shine);
			float opacity=1.-exp(-density*stride*.084);
			light+=fade*opacity*colour;
			fade*=1.-opacity;
		}
		s+=stride;
	}
	float alpha=1.-fade;
	if(alpha<.006){discard;}
	ALBEDO=light/alpha;
	// Leave the special weather visible at its own route while keeping the
	// older wind eye from reading as a permanent chimney above distant Robetta.
	vec2 rb=(CAMERA_POSITION_WORLD.xz-vec2(-942.,150.))/vec2(425.,517.);
	float city_air=1.-smoothstep(.72,1.14,length(rb));
	ALPHA=alpha*(1.-.86*city_air);
}
