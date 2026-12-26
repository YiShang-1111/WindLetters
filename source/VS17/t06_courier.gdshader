shader_type spatial;
render_mode ambient_light_disabled,cull_back;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float evening=0.;
uniform bool soft=false;
uniform bool mantle=false;
uniform vec4 t08_sun = vec4(-.46,.82,-.34,0.);
uniform vec4 t08_hour = vec4(1.,0.,0.,0.);

// Shared by animated hair, cloth and the courier. Godot supplies shadow visibility per fragment.
varying vec3 wl_direct;
varying vec3 wl_bounce;
varying vec3 n;
void vertex(){
 // Skin-space clearance over the shaft and the bound bristles.
 if(mantle){
  float center=1.-smoothstep(.085,.29,abs(VERTEX.x));
  float over=smoothstep(.18,.46,VERTEX.z)*center;
  VERTEX.y=mix(VERTEX.y,max(VERTEX.y,.095+smoothstep(.50,1.04,VERTEX.z)*.12),over);
 }
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec4 al=texture(tex,UV);
 if(al.a<.38)discard;
 float light=smoothstep(-.28,.17,dot(normalize(n),normalize(vec3(-.51,.84,-.28))));
 float rim=pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),3.);
 vec3 tint=mix(vec3(.69,.73,.85),vec3(1.025,1.0,.97),light);
 if(soft)tint=mix(tint,vec3(1.),.65);
 tint*=mix(vec3(1.),vec3(.57,.62,.82),evening);
 ALBEDO=al.rgb*(OUTPUT_IS_SRGB?sqrt(tint):tint)+vec3(.07,.055,.034)*rim;

	vec3 normal08 = normalize(n)*(FRONT_FACING?1.:-1.);
	float key08 = smoothstep(-.14,.21,dot(normal08,t08_sun.xyz));
	float edge08 = pow(max(0.,1.-abs(dot(normalize(NORMAL),normalize(VIEW)))),3.);
	float day08=t08_hour.x;
	float gold08=t08_hour.y;
	float moon08=t08_hour.z;
	float wet08=t08_hour.w;
	vec3 fill08 = vec3(.804,.852,.966)*day08 + vec3(.78,.691,.827)*gold08 + vec3(.514,.589,.804)*moon08;
	vec3 lit08 = vec3(1.046,1.006,.929)*day08 + vec3(1.07,.874,.713)*gold08 + vec3(.68,.776,.982)*moon08;
	vec3 ink08 = mix(fill08,lit08,mix(key08,.55,(soft?.82:.0)));
	ink08 = mix(ink08,vec3(.781,.844,.94)*(1.-moon08*.30),.59*wet08);
	vec3 trim08 = mix(vec3(1.,.88,.59),vec3(.55,.739,1.),moon08);
	vec3 out08 = al.rgb * ink08 + trim08 * edge08 * (.032+.109*key08) * (1.-.51*wet08);

	// Keep the original palette in sun. Separate cool skylight from the direct key
	// so the penumbra can cross the hat, face and hem independently.
	vec3 sky09 = vec3(.674,.725,.818)*day08 + vec3(.604,.556,.708)*gold08 + vec3(.45,.527,.723)*moon08;
	sky09 = mix(sky09,vec3(.712,.759,.876)*(1.-moon08*.30),.75*wet08);
	float skin09 = smoothstep(.40,.82,al.rgb.r)*smoothstep(.027,.136,al.rgb.r-al.rgb.b);
	sky09 += skin09*(vec3(.105,.054,.021)*day08+vec3(.079,.041,.018)*gold08);
	vec3 ambient09 = al.rgb * sky09 * (.91+.09*key08)
		+ vec3(.042,.061,.087)*edge08*(1.-.33*moon08);
	ambient09 = min(ambient09,out08);
	wl_direct = (out08-ambient09)*t08_sun.w;
	wl_bounce = al.rgb * t08_sun.w;
	EMISSION = mix(ALBEDO,ambient09,t08_sun.w);
	ALBEDO = vec3(1.);
	ROUGHNESS=1.;
	SPECULAR=0.;

}

void light(){
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += wl_direct * (.32 * smoothstep(.035,.96,ATTENUATION));
	} else {
		float wrapped09 = smoothstep(-.34,.78,dot(NORMAL,LIGHT));
		DIFFUSE_LIGHT += wl_bounce * min(LIGHT_COLOR*ATTENUATION,vec3(1.)) * (.021+.09*wrapped09);
	}
}
