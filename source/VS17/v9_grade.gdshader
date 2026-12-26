shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D picture : hint_screen_texture, filter_linear, repeat_disable;
uniform vec3 hour_weights = vec3(1.0,0.0,0.0);
uniform vec4 flight11=vec4(0.);
uniform float plaza=0.;
uniform float strength : hint_range(0.0,1.0) = 1.0;
float luminance(vec3 c){ return dot(c,vec3(.2126,.7152,.0722)); }
void fragment(){
	vec2 p=SCREEN_UV;
	vec2 px=SCREEN_PIXEL_SIZE;
	vec3 original=texture(picture,p).rgb;
	vec3 c=original;
	float m=luminance(c);
	// Resolve silhouette/subpixel diagonals in the scene only, before UI draws.
	vec3 nw=texture(picture,p+vec2(-1.,-1.)*px).rgb;
	vec3 ne=texture(picture,p+vec2( 1.,-1.)*px).rgb;
	vec3 sw=texture(picture,p+vec2(-1., 1.)*px).rgb;
	vec3 se=texture(picture,p+vec2( 1., 1.)*px).rgb;
	float a=luminance(nw),b=luminance(ne),d=luminance(sw),e=luminance(se);
	float lo=min(m,min(min(a,b),min(d,e)));
	float hi=max(m,max(max(a,b),max(d,e)));
	float contrast=hi-lo;
	if(contrast>max(.077,hi*.148)){
		vec2 tangent=vec2(-((a+b)-(d+e)),(a+d)-(b+e));
		float reg=max((a+b+d+e)*.03125,.018);
		vec2 dir=clamp(tangent/(min(abs(tangent.x),abs(tangent.y))+reg),vec2(-4.0),vec2(4.0))*px;
		vec3 tap_a=.5*(texture(picture,p-dir/6.).rgb+texture(picture,p+dir/6.).rgb);
		vec3 tap_b=.5*tap_a+.25*(texture(picture,p-dir*.47).rgb+texture(picture,p+dir*.47).rgb);
		float lb=luminance(tap_b);
		float effect=.65*smoothstep(.076,.32,contrast);
		c=mix(c,lb<lo||lb>hi?tap_a:tap_b,effect);
	}
	float y=luminance(c);
	float sunset=hour_weights.y;
	float night=hour_weights.z;
	float high=smoothstep(.70,1.,y);
	float shade=1.-smoothstep(.11,.63,y);
	float mid=smoothstep(.10,.53,y)*(1.-smoothstep(.61,.91,y));
	// Warm sunlit surfaces, blue-grey shaded stone, preserve the heroine's
	// pale face and soften bright cobbles without a global orange filter.
	vec3 cool=(vec3(-.011,.009,.042)*(1.-night*.36)+vec3(-.008,-.002,.014)*sunset);
	vec3 warm=vec3(.023,.008,-.021)*(1.-night)+vec3(.023,-.006,-.025)*sunset;
	vec3 v=c+cool*shade*.72+warm*high*.84;
	float rolloff=.044*high*high;
	float l=luminance(v);
	v *= (l-rolloff+(.017+.012*sunset)*shade+.005*mid)/max(l,.026);
	l=luminance(v);
	float sat=1.055+sunset*.039-night*.072-.055*high;
	v=mix(vec3(l),v,sat);
	vec2 radial=(p-.5)*vec2(1.14,1.);
	v*=1.-(.036+.025*night)*smoothstep(.31,.76,length(radial));
	if(plaza>.001){
		float lum=luminance(v);
		float edge=clamp(contrast-.085,0.,.36);
		float pen=1.-smoothstep(.09,.66,lum);
		vec3 watercolour=v+vec3(.022,.032,.054)*pen+vec3(.009,.012,.022)*mid;
		watercolour+=vec3(-.007,-.011,.013)*smoothstep(.53,.86,lum);
		watercolour-=vec3(.16,.14,.10)*edge*(1.-smoothstep(.25,.65,lum));
		float paper16=smoothstep(.52,.83,lum)*(1.-smoothstep(.89,1.,lum));
		float warm16=paper16*(1.-smoothstep(.04,.26,v.b-v.r));
		watercolour+=vec3(.026,.017,.002)*warm16*(1.-night);
		watercolour+=vec3(.036,.009,.018)*sunset*mid;
		v=mix(v,watercolour,plaza*(1.-night*.67));
	}
	// Reserve the centre for the rider and route. Two short taps soften
	// the passing scenery only at the outer edges, before the HUD is drawn.
	if(flight11.x>.003){
		vec2 ray11=p-vec2(.5,.47);
		float edge11=smoothstep(.29,.63,length(ray11*vec2(1.18,.94)));
		float speed11=flight11.x*edge11*smoothstep(.08,.58,p.y);
		if(speed11>.015){
			vec2 step11=ray11*(.009*speed11);
			vec3 streak11=texture(picture,p+step11).rgb+texture(picture,p-step11).rgb;
			v+=(streak11*.5-original)*(.48*speed11);
		}
	}
	if(flight11.y+flight11.z>.001){
		float border11=smoothstep(.17,.71,length(radial));
		float veil11=flight11.y*(.036+.176*border11);
		vec3 mist11=mix(vec3(.836,.935,1.),vec3(1.,.801,.694),sunset);
		mist11=mix(mist11,vec3(.49,.599,.81),night);
		v=mix(v,mist11,veil11);
		float out11=flight11.z*(1.-flight11.w);
		v+=vec3(1.,.961,.894)*out11*(.096+.042*border11)*max(vec3(0.),1.-v);
	}

	COLOR=vec4(mix(original,clamp(v,0.,1.),strength),1.);
}
