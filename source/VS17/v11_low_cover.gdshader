shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform float view_opacity : hint_range(0.0,1.0) = 1.0;
uniform bool petals = false;

// V13. Two connected footprints remember the recent sweep, including turns.
// xyz carry positions, w carry pressure and the two drift components.
uniform vec4 wash_head = vec4(0.);
uniform vec4 wash_mid = vec4(0.);
uniform vec4 wash_end = vec4(0.);
vec4 nearest_wash(vec3 root,vec3 a,vec3 b) {
	vec3 leg=b-a;
	float u=clamp(dot(root.xz-a.xz,leg.xz)/max(.0004,dot(leg.xz,leg.xz)),0.,1.);
	return vec4(root-a-leg*u,u);
}
vec3 broom_bend(vec3 root) {
	vec2 travel=vec2(wash_mid.w,wash_end.w);
	vec4 a=nearest_wash(root,wash_head.xyz,wash_mid.xyz);
	vec4 b=nearest_wash(root,wash_mid.xyz,wash_end.xyz);
	b.w+=1.;
	vec4 nearest=dot(a.xz,a.xz)<=dot(b.xz,b.xz)?a:b;
	float radius=2.05+1.49*length(travel);
	float r2=dot(nearest.xz,nearest.xz);
	if (r2>=radius*radius) return vec3(0.);
	float across=1.-smoothstep(.013,1.,r2/(radius*radius));
	float trail=1.-smoothstep(.23,2.08,nearest.w);
	float air=1.-smoothstep(3.3,6.3,abs(nearest.y));
	float force=wash_head.w*across*trail*air;
	// Lateral splay at the edges; a rearward slipstream along the centre.
	vec2 aim=nearest.xz*inversesqrt(.21+r2)-travel*.67;
	aim*=inversesqrt(max(1.,dot(aim,aim)));
	return vec3(aim.x,-.57,aim.y)*force;
}
varying vec3 blade_center;
void vertex() {
	blade_center=MODEL_MATRIX[3].xyz;
	if(!petals) {
		VERTEX.x+=VERTEX.y*VERTEX.y*(.18*sin(TIME*1.9+blade_center.z*.38+blade_center.x*.34)+.13);
		NORMAL=vec3(0.,1.,0.);
	}
	if (wash_head.w>0.) {
		// The old flowers are separate heads. Infer the supporting stem height
		// from the two source meshes' scale so their centres bend with it.
		float height=length(MODEL_MATRIX[1].xyz)*(petals?2.67:max(VERTEX.y,0.));
		vec3 anchor=blade_center-vec3(0.,petals?height:0.,0.);
		vec3 shift=broom_bend(anchor)*height*.76;
		// Non-uniformly scaled, yawed instances: project world displacement
		// onto each local axis without disturbing the existing breeze.
		vec3 axes=vec3(dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz),
		               dot(MODEL_MATRIX[1].xyz,MODEL_MATRIX[1].xyz),
		               dot(MODEL_MATRIX[2].xyz,MODEL_MATRIX[2].xyz));
		VERTEX+=(transpose(mat3(MODEL_MATRIX))*shift)/max(axes,vec3(.00001));
	}
}
void fragment() {
	float range=distance(CAMERA_POSITION_WORLD,blade_center);
	float amount=view_opacity*(1.0-smoothstep(38.,73.,range));
	if(amount<.008){discard;}
	if(amount<.996) {
		// A stable, inexpensive dither. No alpha-blended fullscreen blur.
		float h=fract(52.9829189*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
		if(h>amount){discard;}
	}
	vec3 paint=COLOR.rgb*(petals?1.0:(.76+.27*UV.y));
	ALBEDO=OUTPUT_IS_SRGB?paint:pow(max(paint,vec3(.001)),vec3(2.2));
	ROUGHNESS=1.;
}
