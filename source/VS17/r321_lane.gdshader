shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform float evening=0.0;
uniform float breeze=0.0;
varying vec3 world;
void vertex(){
	world=VERTEX;
	if (UV.x==8.){
		float amp=(1.-UV2.y)*.031;
		VERTEX.z+=sin(breeze*1.6+world.y*.42+world.x*2.2)*amp;
	}
	if (UV.x==3.){
		VERTEX.x+=sin(breeze*1.47+world.z*1.3+world.y*.84)*.023*UV.y;
		VERTEX.y+=sin(breeze*1.22+world.x*1.17)*.015*UV.y;
	}
}
float h(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
void fragment(){
	float k=floor(UV.x+.5);
	vec3 c=COLOR.rgb;
	float wash=sin(world.y*2.+world.x*1.97+cos(world.z*2.3))+.7*cos(world.y*1.62+world.z*2.+sin(world.x));
	c*=1.+.021*wash;
	vec2 p=UV2;
	vec2 fw=fwidth(p);
	if (k==5. || k==6.){
		vec2 g=p*(k==5.?vec2(3.3,3.65):vec2(1.38,2.36));
		float a=clamp(max(fw.x,fw.y)*(k==5.?2.6:1.84),.003,.23);
		g.x+=.5*mod(floor(g.y),2.);
		vec2 brick=fract(g);
		vec2 d=abs(brick-.5);
		float rim=smoothstep(.482-a,.485+a,max(d.x,d.y));
		float fade=1.-smoothstep(.032,.18,max(fw.x,fw.y));
		float value=(h(floor(g))-.5)*.117;
		value+=k==5.?.12*(brick.y-.5)+.05*cos(brick.x*6.28):.076*(brick.y-.5);
		c*=1.+fade*(value-.23*rim);
		if(k==6.)c*=.883;
	}
	if(k==7.){c*=1.+.067*sin((p.x*3.+p.y*27.)+1.22*sin(p.y*4.+p.x))* (1.-smoothstep(.015,.12,fw.y));}
	if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(0.)),vec3(2.2));
	ALBEDO=c*(k==4.?.832:.917);
	ROUGHNESS=.934;
	vec3 light=c*vec3(.167,.185,.239)*(1.-.64*evening);
	if(k==1.){
		float glint=smoothstep(.58,.65,fract(.41*p.x+.73*p.y));
		light+=vec3(.089,.147,.20)*(.82+.43*glint)*(1.-evening)+evening*UV.y*vec3(.87,.423,.152);
	}
	if(k==2.)light+=vec3(1.,.63,.22)*(.43+evening*1.25);
	if(k==3.)light+=c*.095;
	EMISSION=light;
}
