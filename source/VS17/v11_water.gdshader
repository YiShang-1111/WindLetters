shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, cull_disabled, depth_draw_never;

// One depth fetch. Straight-alpha transmittance preserves the actual opaque
// bed and submerged geometry, rather than distorting the whole scene buffer.
uniform sampler2D bed_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D current : repeat_enable, filter_linear_mipmap;
uniform float ink_water : hint_range(0.,1.) = 0.;
uniform vec3 ink_hour=vec3(1.,0.,0.);
varying vec3 surface;
varying float creek;

void vertex(){
	surface=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// Sea UVs are [0,1]. Silver Creek is unwrapped in XZ metres.
	creek=step(80.,UV.y);
}

// Project the visible span and coping of a bridge onto the local wave normals.
vec2 arch_image(vec2 p, vec3 ray, vec2 axis, float half_span, float width, float top){
	vec2 side=vec2(-axis.y,axis.x);
	float u=dot(p,axis), v=dot(p,side);
	float crossing=dot(ray.xz,side);
	float dist=(sign(v)*width-v)/(sign(crossing)*max(abs(crossing),.01)+.00001);
	float y=dist*ray.y;
	float x=abs(u+dist*dot(ray.xz,axis))/half_span;
	float arch=top-.88-5.1*(1.-sqrt(max(.0,1.-x*x)));
	float side_view=smoothstep(.0,.25,dist)*smoothstep(.05,.22,abs(crossing));
	float beam=side_view*(1.-smoothstep(.95,1.,x))*smoothstep(arch-.18,arch+.08,y)*(1.-smoothstep(top+.66,top+.9,y));
	float underneath=(1.-smoothstep(width-.3,width+.56,abs(v)))*(1.-smoothstep(.74,1.04,abs(u)/half_span));
	return vec2(beam,underneath);
}

void fragment(){
	vec2 p=surface.xz;
	vec3 delta=CAMERA_POSITION_WORLD-surface;
	float reach=max(.001,length(delta));
	vec3 sight=delta/reach;
	float incidence=clamp(abs(sight.y),0.,1.);
	float dusk=ink_hour.y;
	float night=ink_hour.z;
	float day=ink_hour.x;
	float canal=1.-smoothstep(.96,1.15,length(p/vec2(504.,414.)));
	// A zero reversed-Z sample means open sea with no terrain behind it.
	// The inverse projection handles reversed Z; GLES uses [-1,1] NDC z.
	float raw=textureLod(bed_depth,SCREEN_UV,0.).r;
	float path=75.;
	if(raw>.0000007){
		float ndc_z=OUTPUT_IS_SRGB ? raw*2.-1. : raw;
		vec4 bed=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,ndc_z,1.);
		path=clamp(length(bed.xyz/max(.000001,bed.w))-reach,0.,75.);
	}
	float shallow_path=min(path,16.);
	float column=shallow_path*mix(.37,1.,incidence);
	float t=TIME;
	vec2 advect=vec2(.004,-.003)*t+creek*vec2(-.004,.045)*t;
	float long_wave=texture(current,p*vec2(.008,.018)+advect).r-.50;
	vec2 cross_uv=mat2(vec2(.798,.602),vec2(-.602,.798))*p;
	float curl=texture(current,cross_uv*vec2(.022,.075)+advect*1.17+.019*long_wave).r-.5;
	float tiny=texture(current,p*vec2(.090,.202)-vec2(.027,-.013)*t+long_wave*.04).r-.5;
	float ripple=texture(current,cross_uv*vec2(.044,.14)+vec2(-.017,.034)*t+curl*.012).r-.50;
	float open_wind=(1.-.21*canal)*(1.-.72*smoothstep(88.,318.,reach));
	float swell=long_wave*.56+curl*.76+tiny*.39;
	vec2 tilt=vec2(curl+.44*long_wave+.46*ripple,long_wave+.50*tiny+.57*ripple);
	vec3 normal=normalize(vec3(tilt.x*.27*open_wind,1.,tilt.y*.32*open_wind));
	vec3 reflected=reflect(-sight,normal);
	float glancing=1.-clamp(dot(sight,normal),0.,1.);
	float fresnel=glancing*glancing*glancing;
	float shine=pow(max(.0,dot(reflected,normalize(vec3(-.65,.62,.43)))),64.);
	float sunset=pow(max(0.,dot(reflected,normalize(mix(vec3(-.77,.086,.63),vec3(-.805,.106,-.552),ink_water)))),40.);
	float moon=pow(max(0.,dot(reflected,normalize(vec3(-.56,.635,-.68)))),62.);
	float glitter=smoothstep(.117,.205,ripple+tiny*.52+.26*curl)*open_wind;
	float clarity=1.-exp(-column*mix(.145,.232,creek));

	// Lazurite basin around the walls, with a steel-blue sea and a bright sky at grazing angles.
	vec3 shelf=mix(vec3(.318,.719,.783),vec3(.375,.747,.774),canal);
	vec3 deep=mix(vec3(.161,.378,.567),vec3(.162,.416,.568),canal);
	vec3 body=mix(shelf,deep,clamp(clarity*1.06,0.,1.));
	body+=vec3(.023,.079,.070)*swell;
	// Blue-grey bounced light opens up the long canal view; shallow shelf remains translucent.
	body+=day*canal*mix(vec3(.035,.022,.008),vec3(.099,.057,.035),smoothstep(72.,317.,reach));
	body=mix(body,body*vec3(1.22,.81,.90)+vec3(.053,.007,.020),.77*dusk);
	body=mix(body,body*vec3(.57,.52,.71)+vec3(.021,.021,.069),night);
	
	vec3 sky=vec3(.502,.783,.910)*day+vec3(.884,.528,.411)*dusk+vec3(.308,.441,.708)*night;
	float gleam=shine*day+sunset*dusk+moon*night;
	float reflected_sky=(.031+.50*fresnel)*(1.-.33*canal);
	body=mix(body,sky,reflected_sky);
	body=mix(body,body*vec3(.94,.97,1.),ink_water);
	vec3 ray_colour=day*vec3(.91,.97,.95)+dusk*vec3(1.,.604,.306)+night*vec3(.63,.79,1.);
	vec3 glint=ray_colour*((.052+.64*glitter)*gleam+glitter*.188);
	// Mute sun flecks offshore without losing the clear shelf and foam strip.
	glint*=1.-.20*smoothstep(2.,6.,column)*(1.-max(creek,canal));
	// Narrow moving bands of light appear on the floor, not in the sky.
	vec2 ground_uv=p-sight.xz*min(path,8.);
	// Re-use the same fifth sample beyond the visible caustic range as stretched offshore bands.
	vec2 brush=reach<148.?ground_uv*.101+advect*.63+tilt*.024:p*vec2(.00131,.00613)+advect*.34;
	float lines=texture(current,brush).r;
	float traced=1.-smoothstep(.008,.063,abs(lines-.51+.21*curl));
	float caustic=traced*(1.-smoothstep(.62,5.68,column))*smoothstep(.09,.51,column);
	glint+=vec3(.128,.187,.139)*caustic*day*open_wind*(1.-smoothstep(106.,145.,reach));
	float far_band=smoothstep(155.,380.,reach)*(1.-.79*canal);
	float stipple=smoothstep(.61,.82,lines+long_wave*.16);
	glint+=ray_colour*far_band*(.095*stipple+.078*(lines-.40))*(1.-.68*night);

	float border=1.-smoothstep(.04,.41+.16*long_wave,column);
	float lace=smoothstep(-.19,.19,ripple+curl*.48+tiny*.81);
	float froth=border*(.31+.59*lace)*(1.-.13*canal);
	froth+=creek*.55*smoothstep(.168,.357,abs(curl+.48*tiny))*open_wind;
	froth*=1.-smoothstep(105.,253.,reach);
	vec3 milk=mix(vec3(.86,.945,.904),vec3(.54,.69,.80),night);
	body=mix(body,milk,clamp(froth,0.,1.));
	float optical=shallow_path*mix(.268,.355,canal);
	float coverage=1.-(.695-.47*fresnel)*exp(-optical);
	coverage=clamp(coverage+.31*froth+.07*glitter*gleam,.19,1.);
	coverage=mix(coverage,1.,smoothstep(14.,25.,path));
	// Limit the extra work to the reach between BR22 and BR09.
	vec2 local=p-vec2(-310.,182.);
	if(dot(local-vec2(26.,21.),local-vec2(26.,21.))<2352. && reach<139.){
		vec3 bounce=normalize(vec3(reflected.x,abs(reflected.y),reflected.z));
		vec2 a=arch_image(local,bounce,vec2(.79128,-.61145),12.515,4.5,10.29);
		vec2 b=arch_image(p-vec2(-258.498,224.06),bounce,vec2(.99972,.023735),20.36,4.,10.18);
		float x=dot(local,vec2(.77455,.63251)), z=dot(local,vec2(-.63251,.77455));
		float fade=1.-smoothstep(95.,139.,reach);
		float shade=max(a.y,b.y)*fade;
		float reflection=max(a.x,b.x)*fade;
		body=mix(body,vec3(.126,.342,.392)*(.61+.39*day),.44*shade);
		body=mix(body,mix(vec3(.143,.285,.33),vec3(.655,.729,.71),smoothstep(.05,.74,sight.y))*(.53+.47*day),reflection*.62);
		glint*=1.-.68*shade;
		glint+=ray_colour*shade*(.015+.129*traced+.054*lace)*(.63+.37*day);
		float wharf=smoothstep(22.,23.,x)*(1.-smoothstep(51.,52.,x))*smoothstep(3.,8.,-z+ripple);
		body*=1.-.26*wharf;
	}
	vec3 painted=body*.60;
	vec3 extra=body*.418+glint;
	ALBEDO=OUTPUT_IS_SRGB?painted:pow(max(painted,vec3(.00001)),vec3(2.2));
	EMISSION=OUTPUT_IS_SRGB?extra:pow(max(extra,vec3(.00001)),vec3(2.2));
	ROUGHNESS=.84;
	ALPHA=coverage;
}
