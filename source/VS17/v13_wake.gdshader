shader_type spatial;
render_mode cull_disabled, depth_draw_never, diffuse_lambert_wrap, specular_disabled;

// Same field as Tide. All embellishments are local depth-tested quads, never
// a fullscreen pass, and the V11 transparent water remains untouched.
uniform sampler2D current : repeat_enable, filter_linear_mipmap;
varying vec4 stroke;
varying vec3 point;

void vertex() {
	stroke=INSTANCE_CUSTOM;
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec2 local=2.*UV-1.;
	vec3 tint=vec3(.82,.965,.978);
	float opacity=0.;
	float age=stroke.z;
	if(stroke.x>.8){
		// A short ballistic bead, a soft edge and a minute glint on its tip.
		float radius=length(local);
		opacity=(1.-smoothstep(.38,.99,radius))*.98;
		tint+=vec3(.14,.11,.07)*(1.-smoothstep(.05,.53,length(local+vec2(.15,.23))));
	}else{
		vec2 xz=point.xz;
		float p=texture(current,xz*.101+vec2(.019,-.031)*TIME).r-.5;
		float q=texture(current,xz*.32+vec2(-.06,.084)*TIME).r-.5;
		if(stroke.x>.45){
			// Concentric echoes break apart instead of becoming a perfect target.
			float radial=length(local)+p*.081;
			float outer=1.-smoothstep(.014,.067,abs(radial-.91));
			float inner=1.-smoothstep(.011,.050,abs(radial-.64-.034*q));
			opacity=(outer*.44+inner*.26)*(.26+.74*smoothstep(-.184,.155,p+q*.46));
		}else{
			float across=local.x*(stroke.x<.2?-1.:1.);
			float edge=across-.17-.48*p-.23*q;
			float crest=1.-smoothstep(.025,.225+.1*age,abs(edge));
			float lace=1.-smoothstep(.007,.09,abs(edge-.33-.22*q));
			float foam=(1.-smoothstep(.10,.74,abs(edge+.15)))*smoothstep(-.09,.20,q+.53*p);
			float broken=.41+.59*smoothstep(-.21,.13,p+.58*q-.08*age);
			float under=1.-smoothstep(.0,.31,abs(edge+.42));
			tint=mix(tint,vec3(.068,.373,.441),.77*under);
			opacity=(crest*.88+lace*.49+foam*.51+under*.35)*broken;
			opacity*=1.-smoothstep(.79,1.,abs(across));
		}
	}
	NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
	vec3 paint=tint*.80;
	ALBEDO=OUTPUT_IS_SRGB?paint:pow(paint,vec3(2.2));
	EMISSION=tint*(OUTPUT_IS_SRGB?.21:.097);
	ALPHA=clamp(opacity*stroke.y,0.,.96);
	ROUGHNESS=.85;
}
