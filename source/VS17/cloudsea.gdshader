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
uniform float bay_front=1.;
uniform float spread = 1.0;
uniform vec4 wall_veil = vec4(-200.,-23.,35.,0.);
varying vec3 box_point;

void vertex() {
	box_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float island(vec2 p,vec2 c,vec2 radius){
	float rr=length((p-c)/radius);
	return 1.0-smoothstep(.66,1.10,rr);
}

// Distinct banks occupy lee slopes: the wall and gates stay readable from below.
float volume(vec3 p,float footprint) {
	vec2 q=p.xz;
	float west=island(q,vec2(-232.,-43.),vec2(175.,211.));
	float north=island(q,vec2(-31.,-226.),vec2(225.,120.));
	float shore=island(q,vec2(256.,211.),vec2(160.,152.));
	float amount=max(max(west,north*.94),shore*.89);
	// A brief lower envelope over the south curtain, never a rectangle.
	float w=0.;
	if (wall_veil.w>.01 && abs(p.x-wall_veil.x)<92. && abs(p.z-wall_veil.y)<58.) {
		float cable=length(vec2((p.x-wall_veil.x)*.013,(p.z-wall_veil.y)*.021));
		float vertical=smoothstep(27.05,32.,p.y)*(1.-smoothstep(41.,62.,p.y));
		w=(1.-smoothstep(.32,1.08,cable))*vertical*wall_veil.w;
	}
	if (max(amount,w)<.004) { return 0.0; }
	float y=39.0+12.0*north+7.0*shore;
	float f=texture(field,p*vec3(.008,.023,.008)+vec3(wind_time*.0027,0.0,-wind_time*.0015)).r;
	float g=texture(field,p*vec3(.027,.060,.027)+vec3(.47,1.24,.31)).r;
	float erosion=mix(f,g,.30-.17*footprint);
	float bot=smoothstep(y-7.,y+1.1,p.y+(g-.5)*8.0);
	float top=1.0-smoothstep(y+10.0+(f-.44)*21.0,y+26.0+(f-.42)*22.0,p.y);
	float d0=smoothstep(.50-.035*spread-.058*footprint,.69+.058*footprint,erosion+.135*amount);
	float dry_city=1.0-.92*island(q,vec2(0.,-72.),vec2(99.,61.));
	float open_lake=1.0-.994*island(q,vec2(-254.,47.),vec2(146.,181.))*(1.0-smoothstep(79.0,95.0,p.y));
	vec2 vista_a=vec2(390.0,249.0), vista_b=vec2(-58.0,-104.0);
	vec2 vista_line=vista_b-vista_a;
	float t=clamp(dot(q-vista_a,vista_line)/dot(vista_line,vista_line),0.0,1.0);
	float vd=length(q-(vista_a+vista_line*t));
	float view_dry=1.0-.993*(1.0-smoothstep(47.0,101.0,vd))*smoothstep(10.0,27.0,p.y);
	float moving_lintel=w*smoothstep(.36,.69,f*.76+g*.24+w*.10);
	return max(d0*bot*top*amount*dry_city*open_lake*view_dry,moving_lintel*.90);
}

void fragment() {
	// Low stratus forms as a front closes, even if the camera is stationary.
	if (bay_front<.001) {discard;}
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
	vec3 sun=normalize(vec3(-.54,.67,.52));
	float forward_scatter=pow(max(0.,dot(ray,sun)),6.);
	for (int i=0;i<36;i++) {
		if (i>=steps || offset>leave || trans<.025) { break; }
		vec3 p=ro+ray*offset;
		float d=volume(p,width);
		if (d>.003) {
			float s=volume(p+sun*9.8,width);
			float gain=1.-smoothstep(.015,.69,s);
			float sky=smoothstep(34.,79.,p.y);
			float edge=(1.-d)*(1.-d)*gain;
			float light=.034+.255*sky+.53*gain+.153*edge+.26*max(0.,d-s);
			vec3 c=mix(deep_light.rgb,high_light.rgb,clamp(light,0.,1.));
			c+=high_light.rgb*forward_scatter*edge*.128;
			float opacity=1.-exp(-d*stride*.135*bay_front);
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
