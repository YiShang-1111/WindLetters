shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_disabled;
uniform float retreat=0.;
varying vec3 pos;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	pos=p;
	float bend=COLOR.a;
	float pulse=.63*sin(1.36*TIME+.39*p.x+.24*p.z)+.37*sin(.74*TIME-.238*p.z);
	VERTEX.x+=.029*bend*pulse;
	if(retreat>0.){
		float d=distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
		VERTEX*=1.-smoothstep(.65*retreat,retreat,d);
	}
}
void fragment(){
	vec3 plant=COLOR.rgb;
	float dist=distance(pos,CAMERA_POSITION_WORLD);
	vec3 p=pos*vec3(2.2,3.6,2.5);
	float marks=sin(p.x+sin(p.z*1.7))*sin(p.y+cos(p.x*1.6))+sin(p.z+p.y*.66)*.72;
	plant*=1.+.082*marks*(1.-smoothstep(70.,201.,dist));
	plant=mix(plant,vec3(.35,.54,.62),.53*smoothstep(230.,1000.,dist));
	if(!OUTPUT_IS_SRGB){plant=pow(max(plant,vec3(.001)),vec3(2.2));}
	ALBEDO=plant;
	EMISSION=.034*plant;
	ROUGHNESS=1.;
}

