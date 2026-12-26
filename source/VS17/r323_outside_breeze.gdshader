shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform float wind=0.;
varying vec3 p;
varying float limb;
void vertex(){
	p=VERTEX;
	limb=UV.x;
	float wave=sin(wind*1.4+p.z*.41+p.x*.65)+.465*cos(wind*2.7+p.y*1.62-p.z*.63);
	float w=UV.x*(.054+.025*UV.y)*wave;
	VERTEX.x+=w;
	VERTEX.z+=w*.41;
}
void fragment(){
	vec3 c=COLOR.rgb;
	float brush=sin(p.y*9.62+sin(p.z*8.89+p.x*6.09)+p.x*6.09)*.049;
	float field=cos(p.x*22.06+p.z*10.81+sin(p.y*12.28))*cos(p.z*17.16+p.y*27.65)*.09;
	float sharp=1.-smoothstep(.076,.256,length(fwidth(p)));
	c*=1.+brush+field*sharp;
	if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(0.)),vec3(2.2));
	ALBEDO=c;
	EMISSION=c*(.085+.061*limb+.038*UV.y);
	ROUGHNESS=.983;
}
