shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_never;
uniform float turn=0.;
uniform float night=0.;
varying float alive;
varying float seed;
varying float age;
const float PI2=6.2831853072;
const float gravity=9.8;
const float speed=.37;
const float level=-2.84;
vec3 spill(float a,float t,float s){
	float release=a-speed*t;
	float side=s-.5;
	// Ballistic sheet inherits the wheel tangent; gravity does the rest.
	return vec3(-.72+side*.154-t*(.68+side*.38),
	            2.966*cos(release)-2.966*speed*sin(release)*t-.5*gravity*t*t,
	            2.966*sin(release)+2.966*speed*cos(release)*t-.28*t+side*.145);
}
void vertex(){
	float kind=UV2.y;
	seed=VERTEX.x;
	float o=UV2.x;
	float s=seed;
	float rand0=fract(s*31.414);
	float u=UV.x;
	float v=UV.y;
	float a=mod(turn+o,PI2);
	alive=1.;
	age=v;
	vec3 cam=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	vec3 right=normalize(cross(vec3(0.,1.,0.),cam+vec3(.0001,0.,.0001)));
	float q=turn/PI2;
	if(kind<1.5){
		float l=kind<.5?v:fract(q*23.+s*6.713+o/PI2);
		float t=l*.91;
		float r=a-speed*t;
		float width=.118+.016*sin(o*7.)-.046*l;
		alive=smoothstep(3.49,3.80,r)*(1.-smoothstep(4.23,4.78,r));
		alive*=1.-smoothstep(4.8,5.07,a);
		vec3 p=spill(a,t,s);
		age=l;
		if(kind<.5){
			float flutter=.012+.073*l;
			p.x+=sin(l*28.+turn*14.+s*5.)*flutter;
			p.z+=(.65+.58*l)*flutter*sin(l*21.+turn*19.-s*2.);
			p+=vec3(.61,0.,.87)*u*width*(.39+.64*sin(s*3.14));
		} else {
			p+=vec3(-.31*rand0,0.,(rand0-.5)*1.26)*l;
			p+=right*u*(.015+.036*rand0)+vec3(0.,(v-.5)*(.058+.075*l+.048*rand0),0.);
			alive*=1.-smoothstep(.71,.92,l);
		}
		alive*=smoothstep(level-.054,level+.11,p.y);
		VERTEX=p;
	} else {
		vec3 center=vec3(-.71,level+.033,mix(-2.614,mix(-1.149,1.091,step(1.5,o)),step(.5,o)));
		float impact=cos((turn+o*.336)*14.-.81);
		if(kind<2.5){
			float l=fract(q*(27.+floor(9.*s))+s*13.);
			age=l;
			float h=(.24+.45*rand0)*(.86+.14*impact);
			float f=sin(l*3.14159);
			float z=(s-.5)*.55+sin(87.*s)*l*.89;
			vec3 p=center+vec3(-l*(.16+.752*rand0),h*f,z);
			p+=right*u*(.016+.034*rand0)+vec3(0.,(v-.5)*(.043+.103*abs(l-.48)),0.);
			alive=.39+.53*f;
			VERTEX=p;
		}else{
			float k=v*PI2+turn*2.+s*3.;
			float shift=fract(q*14.+s*3.782);
			float scallop=1.+.08*cos(k*7.+12.*s)+.077*sin(k*3.-turn*6.);
			float radius=(.205+.655*shift+u*(.044+.039*sin(shift*3.14)))*scallop;
			float outward=cos(k)*radius*.64;
			vec3 p=center+vec3(outward-.544*shift,.042*(1.-shift)+.016*sin(k*6.)+.011*u,sin(k)*radius);
			age=shift;
			alive=sin(shift*3.14159)*(.75+.17*impact)*(.64+.28*sin(k*4.+2.*s));
			VERTEX=p;
		}
	}
}
void fragment(){
	float kind=UV2.y;
	float alpha=alive;
	vec3 col=vec3(.83,.974,1.);
	if(kind<.5){
		float web=.5+.24*sin(age*61.+seed*15.-turn*40.)+.21*cos(UV.x*16.+age*13.-turn*14.);
		float edge=smoothstep(.52,.94,abs(UV.x));
		col=mix(vec3(.149,.649,.727),vec3(.935,.983,1.),.23+.34*web+.42*edge);
		alpha*=.34+.28*web+.29*edge;
	} else if(kind<2.5){
		float shape=length(vec2(UV.x,UV.y*2.-1.));
		alpha*=1.-smoothstep(.50,.99,shape);
	} else {
		alpha*=1.-smoothstep(.33,1.,abs(UV.x));
		col=mix(vec3(.38,.784,.812),col,.43+.48*fract(seed*1.913));
	}
	col*=mix(vec3(1.),vec3(.528,.721,.856),night);
	ALBEDO=OUTPUT_IS_SRGB?col:pow(col,vec3(2.2));
	ALPHA=clamp(alpha,0.,.91);
}
