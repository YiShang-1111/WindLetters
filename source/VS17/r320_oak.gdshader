shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform float night=0.;
uniform float turn=0.;
varying vec3 p;
varying float height;

void vertex(){
	p=VERTEX;
	if(UV.x>3.5 && UV.x<4.5){
		float wind=turn*5.+p.y*.87+p.z*1.74;
		VERTEX.z+=UV.y*.081*sin(wind);
		VERTEX.x+=UV.y*.047*cos(wind+2.*p.z);
	}
	height=(MODEL_MATRIX*vec4(VERTEX,1.)).y;
}
void fragment(){
	vec3 c=COLOR.rgb;
	float kind=UV.x;
	float glass=step(4.5,kind);
	float metal=1.-step(.49,abs(kind-2.));
	float wood=1.-step(.49,abs(kind-1.));
	float plant=1.-step(.49,abs(kind-4.));
	float knots=p.y*17.5+p.z*22.+p.x*4.;
	float hash=sin(p.z*2.91+cos(p.y*3.25))+cos(p.x*2.+p.y*2.778);
	float filtered=1.-smoothstep(.35,2.9,fwidth(knots));
	float age=(sin(knots+2.*sin(p.y*2.3+p.z*2.1))+.45*sin(knots*2.65))*.046*filtered;
	float wet=(1.-smoothstep(.15,1.76,height))*(1.-glass);
	c*=1.+age*(.28+.72*wood)+.018*hash;
	c*=mix(vec3(1.),vec3(.56,.78,.82),wet);
	if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(0.)),vec3(2.2));
	ALBEDO=c;
	float edge=1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	vec3 milk=vec3(.75,.96,1.)*(1.-.58*night);
	EMISSION=c*(.077+.081*plant+.078*wood+.101*metal)+vec3(1.,.591,.216)*night*glass*UV.y;
	EMISSION+=milk*edge*edge*(metal*.19+.097*wet);
	ROUGHNESS=.91-.48*metal-.23*wet;
}
