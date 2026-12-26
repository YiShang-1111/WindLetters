shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler3D field : repeat_enable, filter_linear;
uniform int steps : hint_range(8, 36) = 23;
uniform vec3 low_corner = vec3(-462.0, 27.0, -454.0);
uniform vec3 high_corner = vec3(462.0, 92.0, 438.0);
uniform vec4 high_light : source_color = vec4(0.97,0.98,1.0,1.0);
uniform vec4 deep_light : source_color = vec4(0.56,0.68,0.82,1.0);
uniform float wind_time = 0.0;
uniform float spread = 1.0;
uniform sampler3D billows : repeat_enable, filter_linear;
uniform vec3 sunward = vec3(-.58,.69,.44);
varying vec3 box_point;

void vertex() {
	box_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float island(vec2 p,vec2 c,vec2 radius){
	float rr=length((p-c)/radius);
	return 1.0-smoothstep(.66,1.10,rr);
}


uniform bool alpine=false;

float volume(vec3 p,float footprint){
	vec2 q=p.xz;
	float base;
	float cap;
	float amount;
	if (alpine){
		// Bright towers at the sides of the pass, leaving the village and
		// the view through the central saddle open to the sky.
		float left=island(q,vec2(-211.,622.),vec2(161.,177.));
		float right=island(q,vec2(205.,702.),vec2(166.,198.));
		float far_bank=island(q,vec2(-23.,879.),vec2(159.,100.));
		amount=max(max(left,right),far_bank*.83);
		base=104.+14.*right+4.*left;
		cap=62.+24.*left+17.*right;
	} else {
		float basin=island(q,vec2(-755.,-664.),vec2(302.,287.));
		float layer=island(q,vec2(-490.,-747.),vec2(236.,297.));
		float nearcliff=island(q,vec2(-570.,-428.),vec2(210.,142.));
		amount=max(max(basin,layer*.84),nearcliff*.91);
		base=74.+24.*layer+8.*basin;
		cap=61.+7.*layer;
		amount*=1.-.997*island(q,vec2(-474.,-457.),vec2(101.,91.))*smoothstep(73.,95.,p.y);
		amount*=1.-.99*island(q,vec2(-554.,-551.),vec2(110.,99.))*smoothstep(93.,126.,p.y);
	}
	if (amount<.003 || p.y<base-11. || p.y>base+cap+6.) { return 0.; }
	vec3 flow=p+vec3(wind_time*.55,0.,-wind_time*.26);
	float n=texture(field,flow*vec3(.006,.008,.006)).r;
	float lump=1.-texture(billows,flow*.0046+vec3(.32,.89,.51)+(n-.5)*.044).r;
	float detail=.5;
	if (steps>12){detail=texture(field,flow*.019+vec3(.6,wind_time*.0009,.1)).r;}
	float height=(p.y-base)/cap;
	float shaping=.41*n+.59*lump+(detail-.5)*(.27-.21*footprint);
	float cloud=shaping-.452+.18*amount-.38*height*height;
	float blur=.046+.128*footprint;
	float bottom=smoothstep(-9.,8.,p.y-base+(detail-.5)*10.+(n-.5)*10.);
	float ceiling=1.-smoothstep(.79,1.02,height);
	return smoothstep(-blur,.133+blur,cloud)*bottom*ceiling*amount*amount;
}
void fragment() {
	vec3 ro=CAMERA_POSITION_WORLD;
	vec3 ray=normalize(box_point-ro);
	vec3 sg=mix(vec3(-1.0),vec3(1.0),step(vec3(0.0),ray));
	vec3 inv=sg/max(abs(ray),vec3(.00001));
	vec3 a=(low_corner-ro)*inv;
	vec3 b=(high_corner-ro)*inv;
	vec3 n=min(a,b);
	vec3 f=max(a,b);
	float enter=max(0.0,max(n.x,max(n.y,n.z)));
	float leave=min(f.x,min(f.y,f.z));
	float dd=textureLod(scene_depth,SCREEN_UV,0.0).r;
	if (dd>.0000007) {
		vec3 device=vec3(SCREEN_UV*2.0-1.0,dd);
		if (OUTPUT_IS_SRGB) { device.z=dd*2.0-1.0; }
		vec4 eye=INV_PROJECTION_MATRIX*vec4(device,1.0);
		leave=min(leave,length(eye.xyz/eye.w)-.12);
	}
	if (leave<=enter) { discard; }
	float len=leave-enter;
	// Filter distances, not screen pixels. Widen eroded edges at grazing
	// incidence; avoid noisy displacement of the entire sample train.
	float stride=max(.10,len/float(steps));
	float width=smoothstep(5.,34.,stride);
	float jitter=fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))))-.5;
	float offset=enter+stride*(.5+jitter*(.035+.059*width));
	float trans=1.0;
	vec3 tint=vec3(0.0);
	vec3 sun=normalize(sunward);
	float forward_scatter=pow(max(0.,dot(ray,sun)),6.);
	for (int i=0;i<36;i++) {
		if (i>=steps || offset>leave || trans<.025) { break; }
		vec3 p=ro+ray*offset;
		float d=volume(p,width);
		if (d>.003) {
			float s=volume(p+sun*15.2,width);
			float gain=1.-smoothstep(.015,.69,s);
			float sky=alpine?smoothstep(106.,176.,p.y):smoothstep(75.,140.,p.y);
			float edge=(1.-d)*(1.-d)*gain;
			float light=.034+.255*sky+.53*gain+.153*edge+.26*max(0.,d-s);
			vec3 c=mix(deep_light.rgb,high_light.rgb,clamp(light,0.,1.));
			c+=high_light.rgb*forward_scatter*edge*.128;
			float opacity=1.-exp(-d*stride*.096);
			tint+=trans*opacity*c;
			trans*=1.-opacity;
		}
		offset+=stride;
	}
	float alpha=1.-trans;
	if (alpha<.004) { discard; }
	ALBEDO=tint/max(.001,alpha);
	ALPHA=alpha*.99;
}
