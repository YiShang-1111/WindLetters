shader_type sky;
uniform sampler2D ranges17:repeat_enable,filter_linear_mipmap;
uniform float plaza=0.;
uniform float skyline06=0.;
uniform sampler2D air_field06:repeat_enable,filter_linear_mipmap;

uniform vec4 zenith : source_color = vec4(0.26, 0.58, 0.83, 1.0);
uniform vec4 horizon : source_color = vec4(0.69, 0.82, 0.86, 1.0);
uniform vec4 cloud_bright : source_color = vec4(0.98, 0.96, 0.91, 1.0);
uniform vec4 cloud_blue : source_color = vec4(0.55, 0.69, 0.80, 1.0);
uniform float sky_brightness = 1.0;
uniform float atlas_night = 0.0;
uniform float atlas_dusk = 0.0;
uniform float v9_ink = 0.0;
uniform sampler2D sky_field : repeat_enable, filter_linear_mipmap;
uniform vec4 sky_weather = vec4(.53,0.,.08,0.);
uniform vec4 bay_air : source_color=vec4(.69,.83,.97,0.);
uniform float sky_time = 0.;

float rand2(vec2 q) {
	return fract(sin(dot(q, vec2(31.347, 73.561))) * 43758.54531);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(rand2(i),rand2(i+vec2(1.0,0.0)),f.x),mix(rand2(i+vec2(0.0,1.0)),rand2(i+vec2(1.0,1.0)),f.x),f.y);
}
float fbm(vec2 p){
	float a = 0.53;
	float s = 0.0;
	mat2 r = mat2(vec2(0.86,0.5),vec2(-0.5,0.86));
	for (int i = 0; i < 5; i++){
		s += a * vnoise(p);
		p = r*p*2.08 + vec2(7.0,3.2);
		a *= 0.49;
	}
	return s;
}
float cover(vec2 p){
	vec2 ripple = vec2(vnoise(p*1.07 + 22.0),vnoise(p*1.19 + 16.0))*0.45;
	return fbm(p + ripple)*0.79 + 0.21*vnoise(p*0.54+1.2);
}
void sky() {
	// The sea plane clips at the camera far plane. Its apparent dip varies with
    // altitude: blend the skyline to the colour of depth fog at that boundary.
    float horizon_dip=clamp(POSITION.y/3230.,0.,.25);
    float sky_height=EYEDIR.y+horizon_dip*(1.-smoothstep(-.03,.45,EYEDIR.y));
    float y=max(sky_height,0.);
	vec3 tint = mix(horizon.rgb,zenith.rgb,1.0-pow(1.0-y,3.25));
	// Rich blue negative space above a paler lower sky.
	tint *= mix(vec3(1.),mix(vec3(.57,.76,.94),vec3(.55,.62,.83),atlas_night),smoothstep(.03,.74,y));
	vec3 azure=mix(vec3(.155,.498,.797),vec3(.092,.163,.327),atlas_night);
	azure=mix(azure,vec3(.237,.227,.512),atlas_dusk*.81);
	float air=1.-exp(-y*(9.7-4.6*atlas_dusk));
	vec3 at_horizon=mix(horizon.rgb,vec3(1.,.652,.482),atlas_dusk*.67);
	vec3 painted=mix(at_horizon,azure,air*.88+.12*smoothstep(.10,.72,y));
	float pale=exp(-max(0.,y)*24.)*(1.-atlas_night)*(.013+.046*atlas_dusk);
	painted+=vec3(.98,.77,.55)*pale;
	tint=mix(tint,painted,v9_ink);
	vec3 dir = LIGHT0_ENABLED ? normalize(LIGHT0_DIRECTION) : normalize(vec3(-0.4,0.73,0.55));
	float l = max(0.0,dot(EYEDIR,dir));
	tint += vec3(1.0,0.79,0.58)*(0.045*pow(l,9.0)+0.077*pow(l,72.0));
	vec2 drift = vec2(0.0, 0.0);
	vec2 p = EYEDIR.xz/(0.17+y)*2.75 + drift + vec2(4.3,-2.1);
	vec2 g = vec2(-0.18,0.13);
	float n = cover(p);
	float opacity = smoothstep(.508,.621,n)*smoothstep(.009,.087,sky_height)*(1.-.95*smoothstep(.34,.66,y));
	float soft = smoothstep(-0.04,0.10,cover(p+g)-n+0.033);
	float rim = 1.0-smoothstep(0.46,0.62,n);
	vec3 cloud = mix(cloud_blue.rgb,cloud_bright.rgb,clamp(soft*0.75+rim*0.40,0.0,1.0));
	cloud = mix(horizon.rgb,cloud,smoothstep(0.025,0.30,y));
	// Shape broad cloud masses with a cool underside and a narrow sunward edge.
	float clear08=v9_ink*(1.-sky_weather.y)*(1.-atlas_night);
	float face08=smoothstep(.27,.91,soft);
	float shell08=smoothstep(.47,.57,n)*(1.-smoothstep(.57,.645,n));
	vec3 light08=mix(vec3(1.,.981,.918),vec3(1.,.719,.496),atlas_dusk);
	vec3 base08=mix(vec3(.567,.752,.932),vec3(.622,.505,.695),atlas_dusk);
	vec3 tower08=mix(base08,light08,clamp(face08+.43*shell08,0.,1.));
	cloud=mix(cloud,tower08,.69*clear08*smoothstep(.028,.19,y));
	opacity=mix(opacity,smoothstep(.512,.574,n)*smoothstep(.021,.108,sky_height)*(1.-smoothstep(.42,.76,y)),.58*clear08);
	vec3 moon_dir = normalize(vec3(-.56,.635,-.68));
	float moon_dot = max(0.,dot(normalize(EYEDIR),moon_dir));
	float moon_albedo=1.;
	if(moon_dot>.9990 && atlas_night>.025 && v9_ink>.01){
		vec3 moon_side=normalize(cross(vec3(0.,1.,0.),moon_dir));
		vec3 moon_up=cross(moon_dir,moon_side);
		vec2 moon_face=vec2(dot(EYEDIR,moon_side),dot(EYEDIR,moon_up))*27.2;
		float maria=.65*fbm(moon_face*2.8+4.7)+.35*vnoise(moon_face*6.7);
		moon_albedo=1.-.22*smoothstep(.42,.69,maria)*v9_ink;
	}
	vec3 moon = vec3(.85,.93,1.0)*(smoothstep(.99942,.99960,moon_dot)*1.24*moon_albedo+pow(moon_dot,135.)*.14);
	vec2 star_grid = vec2(atan(EYEDIR.x,EYEDIR.z)*181.,EYEDIR.y*178.);
	vec2 star_cell = floor(star_grid);
	vec2 star_pos = vec2(rand2(star_cell+vec2(2.,14.)),rand2(star_cell+vec2(19.,9.)))*.52+.24;
	float star = smoothstep(.27,.07,length(fract(star_grid)-star_pos))*step(.955,rand2(star_cell+.72));
	vec3 sunset_dir = normalize(mix(vec3(-.77,.086,.63),vec3(-.805,.106,-.552),v9_ink));
	float disk = max(0.,dot(EYEDIR,sunset_dir));
	tint += atlas_dusk*vec3(.93,.43,.12)*(pow(disk,28.)*.28+smoothstep(.9993,.99972,disk)*.93);
	float sunwash=pow(disk,13.)*exp(-y*4.2);
	tint+=v9_ink*atlas_dusk*vec3(.23,.123,.041)*sunwash;
	tint += atlas_night*(moon+vec3(.70,.81,1.)*star*smoothstep(.04,.38,y)*.65);
	// Airborne strata are different elevations, not copies of one layer.
	// Leave the sky radiance cache independent of scrolling weather.
	float clear_eye09=0.;
    if (!AT_CUBEMAP_PASS && sky_height>.008) {
		// Preserve a deep-blue window behind the actual eye, only in
		// the cliff and sky-city views where the local vortex is present.
		vec3 toward_eye=normalize(vec3(-795.,338.,-685.)-POSITION);
		float region=(1.-smoothstep(180.,510.,length(POSITION.xz-vec2(-570.,-526.))))*smoothstep(49.,114.,POSITION.y);
		float sky_eye=smoothstep(.862,.983,dot(EYEDIR,toward_eye))*region;
		clear_eye09=sky_eye;
		tint*=mix(vec3(1.),vec3(.70,.84,1.04),sky_eye*(1.-sky_weather.y*.70));
		vec2 swirl=vec2(.0034*sky_time,-.0012*sky_time);
		vec2 lower=POSITION.xz+EYEDIR.xz*clamp((218.-POSITION.y)/max(.048,y),75.,4800.);
		vec2 upper=POSITION.xz+EYEDIR.xz*clamp((530.-POSITION.y)/max(.08,y),140.,6500.);
		float broad=texture(sky_field,lower*.0017-swirl).r;
		float rough=texture(sky_field,lower*.0049+vec2(.16,.39)-swirl*.86).r;
		float mass=.80*broad+.20*rough;
		float carrier=smoothstep(.545-sky_weather.x*.15,.71-sky_weather.x*.23,mass);
		float thick=carrier*sky_weather.x*(1.-smoothstep(.53,.98,y))*smoothstep(.018,.155,y);
		float slant=texture(sky_field,(lower+vec2(-27.,31.))*.0017-swirl).r-broad;
		vec3 lower_tone=mix(cloud_blue.rgb*mix(.95,.58,sky_weather.y),cloud_bright.rgb,
			smoothstep(-.053,.078,slant+.014)*(1.-.50*sky_weather.y));
		lower_tone=mix(horizon.rgb,lower_tone,smoothstep(.05,.33,y));
		vec2 shear=vec2(upper.x+.64*upper.y,upper.y-.27*upper.x);
		float wisps=texture(sky_field,shear*vec2(.00065,.0028)+vec2(.51,.77)-swirl*.55).r;
		float cirrus=smoothstep(.57,.79,wisps)*smoothstep(.09,.50,y)*(.20+.52*sky_weather.x);
		float through_eye=1.-.97*sky_eye;
		vec3 back_squall=mix(horizon.rgb*vec3(.77,.84,.91),vec3(.337,.414,.512)*(1.-.64*atlas_night),smoothstep(.03,.63,y));
		tint=mix(tint,back_squall,sky_weather.y*(.42+.31*carrier)*through_eye);
		tint=mix(tint,cloud_bright.rgb*.96,cirrus*(1.-atlas_night*.58)*through_eye);
		tint=mix(tint,mix(lower_tone,cloud_blue.rgb*.86,sky_weather.z*.55),thick*(1.-atlas_night*.33)*through_eye);
		opacity*=mix(.37,1.02,smoothstep(.10,.64,sky_weather.x))*through_eye;
		cloud=mix(cloud,lower_tone,sky_weather.y*.62);
	}
	COLOR = mix(tint,cloud,opacity*(1.-.55*atlas_night)*(1.-.95*smoothstep(.945,.99,moon_dot))) * sky_brightness;
    // Low-horizon cirrus follows the existing animated weather field at altitude.
    if (!AT_CUBEMAP_PASS) {
        vec2 stratum=EYEDIR.xz/max(.065,y+.078)+sky_time*vec2(.00047,.00017);
        float shore=texture(sky_field,.121*stratum).r;
        float crest=texture(sky_field,.354*stratum).r;
        float bank=smoothstep(.586-.126*sky_weather.x,.725-.113*sky_weather.x,shore*.65+crest*.35);
        bank*=smoothstep(.005,.041,y)*(1.-smoothstep(.075,.168,y))*(1.-.82*atlas_night)*(1.-sky_weather.y);
        COLOR=mix(COLOR,cloud_bright.rgb*sky_brightness,bank*.76);
        COLOR=mix(COLOR,bay_air.rgb,(1.-smoothstep(.0,.078,sky_height))*bay_air.a);
    }
    float ink=plaza*(1.-atlas_night)*(1.-sky_weather.y);
    COLOR=mix(COLOR,vec3(.41,.77,.96),ink*.29*smoothstep(.06,.38,y)*(1.-opacity));
    COLOR=mix(COLOR,cloud_bright.rgb*sky_brightness,ink*.32*smoothstep(.29,.65,opacity));
    // Wind-shaped banks on the celestial sphere. Angles are in radians.
    // The nearer traversable cloud cells, rain and their lighting stay in world space.
    float art06=skyline06*(1.-clear_eye09)*(1.-smoothstep(.06,.76,sky_weather.y));
    if(!AT_CUBEMAP_PASS && art06>.0001 && y>.002){
        float elev=asin(clamp(y,0.,1.));
        float bearing=abs(EYEDIR.y)>.999999 ? 0. : atan(-EYEDIR.x,-EYEDIR.z);
        vec2 heading=vec2(bearing*.159154943+.5,(elev+.04)/1.10);
        float rise09=max(0.,POSITION.y-70.);
        float altitude=min(POSITION.y,70.)-21.+rise09/(1.+rise09/70.);
        float heat=atlas_dusk;
        float vapor=smoothstep(.24,.82,sky_weather.x);
        float shade=pow(1.-smoothstep(.02,.93,elev),2.);
        vec3 blue06=mix(vec3(.071,.417,.815),vec3(.692,.90,1.),shade);
        blue06=mix(blue06,vec3(.173,.249,.514)+vec3(.855,.416,-.055)*pow(shade,1.63),heat);
        float west=pow(disk,6.);
        blue06+=vec3(1.,.66,.27)*heat*west*(.158+.46*pow(disk,47.));
        blue06+=vec3(1.,.92,.74)*(.093*pow(l,9.)+.235*pow(l,110.))*(1.-heat);
        float cirrus06=textureLod(sky_field,EYEDIR.xz*vec2(.49,.91)+sky_time*vec2(-.00023,.00019),1.).r;
        blue06+=.061*smoothstep(.494,.726,cirrus06)*smoothstep(.26,.73,elev);
        vec3 wash06=mix(COLOR,blue06*sky_brightness,.878-.36*vapor);
        // Altitude and position parallax are intentionally small at this range.
        vec2 offset09=POSITION.xz-vec2(46.,66.);
        float reach09=length(offset09);
        float extra09=max(0.,reach09-100.);
        offset09*=(min(reach09,100.)+extra09/(1.+extra09/180.))/max(.0001,reach09);
        float sideways=dot(offset09,vec2(-cos(bearing),sin(bearing)));
        vec2 gust06=vec2(sky_time*.000244140625+sideways*.000096,altitude*.00059);
        vec2 band=heading+gust06;
        vec2 flow=vec2(cos(bearing),sin(bearing))*.36+elev*vec2(.33,.57);
        float eddy=textureLod(sky_field,flow+sky_time*vec2(.00073242,.00048828),.6).r-.5;
        band+=vec2(.002,.016)*eddy;
        vec2 cloud06=textureLod(air_field06,band,.22).rg;
        vec2 relief17=textureLod(air_field06,band+vec2(-.0014,.011),.62).rg;
        float crest17=max(0.,cloud06.r-relief17.r);
        float lit06=smoothstep(.117,.957,cloud06.g+.178*eddy+.14*(cloud06.y-relief17.y));
        vec3 underside=mix(vec3(.521,.707,.90),vec3(.449,.378,.604),heat);
        vec3 top06=mix(vec3(1.024,1.015,.992),vec3(1.015,.75,.533),heat);
        vec3 plume=mix(underside,top06,lit06);
        plume+=vec3(.096,.085,.055)*crest17*(1.-.5*heat);
        plume+=vec3(.118,.073,.024)*heat*west*lit06;
        plume=mix(plume,vec3(.818,.905,.972),.23*shade*(1.-heat));
        float window06=smoothstep(.034,.116,elev)*(1.-smoothstep(.769,.956,elev));
        float mask06=cloud06.r*window06*(1.-smoothstep(.988,.999,disk)*heat);
        wash06=mix(wash06,plume*sky_brightness,.943*mask06);
        float sunset06=heat*(.48*pow(disk,319.)+.83*smoothstep(.99929,.99973,disk));
        wash06+=sunset06*vec3(1.,.694,.369);
        // Preserve celestial luminance, the moon and stars above the ridges.
        wash06=mix(wash06,COLOR,atlas_night);
        if(elev<.34){
            vec2 st17=vec2(heading.x,elev/.41);
            vec2 scroll17=vec2(sideways*.000043,altitude*.00057);
            vec4 far17=textureLod(ranges17,st17+scroll17*.67,.22);
            vec4 mid17=textureLod(ranges17,st17+scroll17*1.24,.17);
            vec4 foot17=textureLod(ranges17,st17+scroll17*1.91,.12);
            vec3 relief=vec3(far17.r,mid17.g,foot17.b);
            vec3 cover17=smoothstep(vec3(.06),vec3(.51),relief);
            relief=mix(vec3(.61),clamp((relief-.35)/.65,0.,1.),smoothstep(vec3(.36),vec3(.58),relief));
            float mist17=far17.a-.5;
            float dusk17=heat*west;
            vec3 farhill=mix(vec3(.395,.618,.825),vec3(.718,.859,.944),relief.x);
            vec3 midhill=mix(vec3(.245,.432,.641),vec3(.565,.735,.831),relief.y);
            vec3 lowhill=mix(vec3(.112,.311,.442),vec3(.336,.619,.654),relief.z);
            vec3 fill17=mix(vec3(.838,.938,.983),vec3(.997,.776,.647),heat);
            float pool17=1.-smoothstep(.043,.138,elev+.037*mist17);
            vec3 hills=mix(farhill,midhill,cover17.y);
            hills=mix(hills,fill17,pool17*.42);
            hills=mix(hills,lowhill,cover17.z);
            float distant17=1.-.38*cover17.y-.38*cover17.z;
            hills=mix(hills,vec3(.352,.282,.472)+.189*distant17+.245*dusk17+vec3(.127,.069,.028)*dot(relief,cover17)*.57,heat);
            hills=mix(hills,vec3(.064,.108,.22)+vec3(.101,.149,.216)*distant17+.046*mist17,atlas_night);
            float ribbon17=1.-smoothstep(.003,.024,abs(elev-.098+.039*mist17+.014*eddy));
            hills=mix(hills,fill17,(1.-atlas_night)*(.22*pool17+.25*ribbon17*smoothstep(.32,.72,mid17.a)));
            hills=mix(hills,bay_air.rgb,.78*(1.-smoothstep(.014,.084,elev)));
            wash06=mix(wash06,hills,max(cover17.x,max(cover17.y,cover17.z))*(1.-.27*vapor));
        }
        COLOR=mix(COLOR,wash06,art06*smoothstep(.005,.068,y));
    }

}
