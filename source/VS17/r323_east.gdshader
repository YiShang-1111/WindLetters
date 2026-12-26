shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D patterns: source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D craft: source_color,filter_linear_mipmap,repeat_disable;
uniform float evening=0.;
varying vec3 tint;
varying flat float code;
varying vec2 atlas;
varying flat float tiled;
void vertex(){
	float k=floor(UV2.x/256.);
	vec3 c=vec3(mod(UV2.x,256.),floor(UV2.y/256.),mod(UV2.y,256.))/255.;
	if(!OUTPUT_IS_SRGB)c=pow(c,vec3(2.2));
	tint=c;
	float a=12.;
	tiled=0.;
	if(k==2.){UV*=vec2(.217,.234);tiled=1.;a=13.;}
	if(k==3.){UV*=vec2(.245,.257);tiled=1.;a=14.;}
	if(k==4.){UV*=vec2(.527,.527);tiled=1.;a=23.;}
	if(k==5.){UV*=vec2(.226,.307);tiled=1.;a=14.;}
	if(k==16.){UV*=vec2(.214,.292);tiled=1.;a=15.;}
	if(k>=12.&&k<=14.){UV=UV*.413+.5;a=18.+k-12.;}
	if(k>=20.&&k<=31.)a=mod(k-20.,6.);
	if(k>=32.&&k<=37.)a=k-26.;
	if(k==42.)a=22.;
	if(k==45.)a=21.;
	atlas=vec2(mod(a,6.)/6.,floor(a/6.)*.25);
	code=k;
}
void fragment(){
	float k=code;
	vec3 c=tint;
	vec3 glow=vec3(0.);
	vec2 size=vec2(.164,.246);
	vec2 dx=dFdx(UV)*size;
	vec2 dy=dFdy(UV)*size;
	if(k==10.||k==15.){
		c=textureGrad(patterns,UV,dx/size*.55,dy/size*.55).rgb;
		glow=c*(.055+evening*.237);
	}else if(k==11.){
		glow=c*(.58+evening*1.44);
	}else if(k!=0.){
		vec2 p=mix(clamp(UV,vec2(0.),vec2(1.)),fract(UV),tiled);
		vec2 st=atlas+vec2(.00133,.002)+size*p;
		vec3 detail=textureGrad(craft,st,dx*.795,dy*.795).rgb;
		if(k>=20.&&k<=31.){
			float glass=smoothstep(-.075,.035,detail.b-detail.r)*(1.-smoothstep(.62,.84,detail.r));
			if(k>=26.){
				glow+=evening*.84*glass*vec3(1.,.587,.247);
				detail=mix(detail,detail*vec3(1.16,.74,.51),glass*evening);
			}
			glow+=vec3(.056,.084,.111)*glass*(1.-evening);
		}
		c*=detail;
		if(tiled>.5)c*=1.126;
		if(k==45.)c*=1.267;
		if(k==1.)c*=1.065;
	}
	ALBEDO=c*.881;
	ROUGHNESS=.965;
	EMISSION=glow+c*vec3(.184,.192,.228)*(1.-.74*evening);
}
