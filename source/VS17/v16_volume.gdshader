shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
uniform sampler2D opaque_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler3D sculpt : repeat_disable, filter_linear;
uniform sampler3D curl : repeat_enable, filter_linear;
uniform vec3 center;
uniform vec2 crown;
uniform int phase;
uniform vec3 half_box;
uniform vec3 inv_extent;
uniform vec3 transport;
uniform vec3 drift;
uniform vec3 sunward = vec3(-.60,.73,.38);
uniform vec4 lit : source_color = vec4(1.,1.,.96,1.);
uniform vec4 shade : source_color = vec4(.52,.60,.72,1.);
uniform float fade = 1.;
uniform float amount = 1.;
uniform int budget = 29;
varying vec3 box_point;
void vertex() {
	box_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec3 ro=CAMERA_POSITION_WORLD;
	vec3 ray=normalize(box_point-ro);
	vec3 inv=mix(vec3(-1.),vec3(1.),step(vec3(0.),ray))/max(abs(ray),vec3(.00001));
	vec3 a=(center-half_box-ro)*inv;
	vec3 b=(center+half_box-ro)*inv;
	vec3 start3=min(a,b);
	vec3 end3=max(a,b);
	float near_t=max(0.,max(start3.x,max(start3.y,start3.z)));
	float far_t=min(end3.x,min(end3.y,end3.z));
	// Godot 4.7 uses reversed Z. In Compatibility the inverse projection
	// expects OpenGL clip-space [-1,1], even though depth is sampled as [0,1].
	float depth=textureLod(opaque_depth,SCREEN_UV,0.).r;
	if (depth>.0000001) {
		float z=OUTPUT_IS_SRGB?depth*2.-1.:depth;
		vec4 view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
		far_t=min(far_t,length(view.xyz/view.w)-.012);
	}
	float length_t=far_t-near_t;
	if (length_t<=.001) { discard; }
	bool lite=budget<=15;
	int count=min(budget,max(5,int(ceil(length_t*1.22))));
	float inv_count=1./float(count);
	float jitter=fract(52.9829189*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))))-.5;
	float bias=.5+jitter*mix(lite?.34:.18,lite?.61:.47,smoothstep(30.,116.,near_t));
	float quart=.75*(1.-smoothstep(0.,65.,near_t));
	float trans=1.;
	vec3 scattered=vec3(0.);
	float glow=pow(max(0.,dot(ray,sunward)),6.);
	float ambient=.185+.06*max(dot(ray,sunward),0.);
	float sigma=.282*amount;
	float t0=near_t;
	float front17=1.-smoothstep(2.,14.,near_t);
	float rim17=pow(max(dot(ray,sunward),0.),16.);
	float day17=phase==0?1.:0.;
	for (int step_id=0;step_id<29;++step_id) {
		if (step_id>=count || trans<.003) { break; }
		float f=float(step_id+1)*inv_count;
		float t1=near_t+length_t*f*(1.-quart+quart*f);
		float ds=t1-t0;
		vec3 p=ro+ray*(t0+ds*bias);
		t0=t1;
		vec3 n=textureLod(curl,(p-transport)*.0105,0.).rgb;
		vec3 w=vec3(.5);
		if (!lite) { w=textureLod(curl,(p-drift)*.042,0.).rgb; }
		vec3 shift=(n-.5)*vec3(13.,9.,13.)+(w-.5)*2.1;
		vec3 uv=.5+(p-center+shift)*inv_extent;
		uv.y+=max(0.,uv.y-.32)*max(0.,crown.x+crown.y*(uv.x-.5)*2.);
		vec2 body=textureLod(sculpt,uv,0.).rg;
		if (body.x<=.014) { continue; }
		float fringe=body.x-.215+.32*(n.z-.5)+.13*(w.x-.5)-.12*(1.-amount);
		float veil=smoothstep(.014,.20,body.x)*smoothstep(-.147,.31,fringe);
		float mass=clamp(.79+.50*(n.y-.5)+.48*(w.z-.5),.36,1.);
		float density=veil*mass;
		if(density<.001) { continue; }
		float sky=1.-body.y;
		float facing=sky;
		if (!lite && t0>9.) {
			float shadow=textureLod(sculpt,uv+sunward*(12.*inv_extent),0.).r;
			float flank17=textureLod(sculpt,uv+sunward*(4.8*inv_extent),0.).r;
			facing=1.-smoothstep(.052,.59,.56*shadow+.44*flank17);
		}
		facing=mix(sky,facing,smoothstep(9.,28.,t0));
		float edge=(1.-veil)*facing;
		float detail=.154*(n.x-.5)+.16*(w.y-.5)+.12*(w.z-.5);
		// Wind stretches the small pools of skylight through the optically
		// thick interior. Keep it in world space; integrate only the section
		// in front of the first opaque surface (including the rider).
		float chamber=smoothstep(.39,.80,body.x)*smoothstep(.48,.93,body.y);
		if (chamber>.005) {
			vec3 q=p-drift*1.12;
			vec3 wind=vec3(.91*q.x-.41*q.z, q.y+.08*q.x, .41*q.x+.91*q.z);
			vec3 eddy=wind*vec3(.029,.092,.054)+.085*(w.zyx-.5)+.074*(n-.5);
			vec3 mist=textureLod(curl,eddy,0.).rgb;
			float billow=smoothstep(.30,.72,mist.x+.32*(w.y-.5)+.24*(mist.z-.5));
			detail+=chamber*(.46*(billow-.34)+.26*(w.z-.5)+.19*(n.x-.5));
		}
		float light=ambient+.34*sky+.32*facing+.14*smoothstep(.19,.83,uv.y)+detail;
		float window17=smoothstep(.4,.66,n.x+.37*(w.y-.5)+.21*(n.y-.5));
		float pocket17=chamber*(1.-smoothstep(9.,38.,t0));
		light+=pocket17*(.29*window17+.082+.085*glow);
		vec3 col=mix(shade.rgb,lit.rgb,clamp(light,0.,1.));
		col+=lit.rgb*(.045+.24*glow)*edge;
		// Match the distant banks' blue underside, warm tops and two levels of light.
		// Blend back to turbulent scattering within the first metres of the ray.
		if (phase!=2) {
			float height=smoothstep(.203,.754,uv.y);
			float brush=.096*(n.x-.5)+.063*(w.y-.5);
			float pools=.126*(n.y-.46)+.086*(w.z-.52);
			float under=smoothstep(.162,.34,uv.y);
			float shelf=.5+.5*sin(24.*uv.y+3.2*n.x+1.9*w.x);
			float key=.058+.331*height+.215*sky+.322*facing+brush+pools;
			key+=.118*smoothstep(.28,.86,sky+.3*facing)+.055*window17;
			key-=.117*(1.-height)*smoothstep(.16,.81,body.y);
			float summit17=smoothstep(.53,.81,uv.y)*(1.-smoothstep(.37,.94,body.y));
			key=mix(key,.86+.12*sky+brush+.045*window17,summit17*.46);
			if (phase==1) {
				// Blend lateral occlusion into diffuse skylight on the crown at low sun angles.
				float high17=smoothstep(.37,.67,uv.y+.052*(n.x-.5));
				key=mix(key,.28+.45*height+.18*sky+.072*facing+brush+.65*pools,high17*.91);
			}
			key+=.104*(1.-height)*(.8*shelf+.52*under-.52);
			key+=.055*(1.-veil);
			float tone=mix(smoothstep(.035,1.12,key),.39*smoothstep(.295,.514,key)+.61*smoothstep(.55,.863,key),.38);
			vec3 paint=mix(shade.rgb,lit.rgb,tone);
			float air=smoothstep(88.,472.,near_t);
			float rain=smoothstep(.866,.97,amount);
			if(phase==0){
				paint=mix(paint,vec3(.818,.905,.972),.22*air);
			}else{
				paint+=vec3(.118,.073,.024)*glow*tone;
			}
			paint=mix(paint,mix(vec3(.53,.622,.727),vec3(.91,.918,.934),tone),rain*.72);
			paint+=vec3(.133,.105,.063)*edge*(.43+.57*glow)+vec3(.095,.066,.039)*rim17*tone;
			paint=mix(paint,vec3(.84,.927,.985),.13*air*day17);
			col=mix(col,paint,smoothstep(4.,37.,length(p-ro)));
		}
		// Short rays end at opaque geometry. Attenuate the first few metres
		// gradually, so the rider remains readable even in a thick bank.
		float path17=t0-ds*.5;
		float extinction17=mix(1.,.46+.54*smoothstep(1.7,12.,path17),front17);
		extinction17*=1.-.23*window17*pocket17;
		float opacity=1.-exp(-sigma*ds*density*extinction17);
		scattered+=trans*opacity*col;
		trans*=1.-opacity;
	}
	float alpha=1.-trans;
	if (alpha<.0015) { discard; }
	ALBEDO=scattered/max(alpha,.0001);
	ALPHA=(trans<.004?1.:alpha)*fade;
}
