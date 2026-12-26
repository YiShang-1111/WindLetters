shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
varying vec3 rock;

void vertex() { rock=VERTEX; }

float grit(vec3 p) {
	p=fract(p*vec3(.1031,.119,.093));
	p += dot(p,p.yzx+19.05);
	return fract((p.x+p.y)*p.z);
}
float noise3(vec3 p) {
	vec3 i=floor(p),h=fract(p);
	h=h*h*(3.0-2.0*h);
	return mix(mix(mix(grit(i),grit(i+vec3(1,0,0)),h.x),mix(grit(i+vec3(0,1,0)),grit(i+vec3(1,1,0)),h.x),h.y),
	           mix(mix(grit(i+vec3(0,0,1)),grit(i+vec3(1,0,1)),h.x),mix(grit(i+vec3(0,1,1)),grit(i+vec3(1,1,1)),h.x),h.y),h.z);
}
void fragment() {
	float wear=noise3(rock*vec3(.34,.18,.37));
	float cracks=noise3(rock*vec3(.79,.067,.79));
	float slabs=rock.y*.67+(wear-.5)*.55+sin(rock.x*.11+rock.z*.09)*.32;
	float line=pow(.5+.5*cos(6.28318*slabs),10.0);
	vec3 c=COLOR.rgb*(.84+.15*wear-.069*line-.088*pow(cracks,5.0));
	ALBEDO=c;
	ROUGHNESS=.96;
}
