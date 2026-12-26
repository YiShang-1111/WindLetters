shader_type spatial;
render_mode cull_disabled;
uniform vec4 water_tint:source_color=vec4(.36,.65,.69,1.);
varying vec2 spot;
void vertex(){spot=VERTEX.xz;}
void fragment(){
	float r=length(spot);
	float swell=.5+.5*sin(14.*r-TIME*2.);
	float glint=.5+.5*sin(spot.x*6.8+spot.y*7.7+TIME*.9)*sin(spot.y*6.1+TIME*.75);
	float ring=pow(swell,8.)*(1.-smoothstep(4.8,6.68,r));
	float solar=pow(glint,12.)*.27;
	ALBEDO=mix(water_tint.rgb,vec3(.72,.84,.80),ring*.21+solar);
	ROUGHNESS=.34;
	SPECULAR=.45;
	NORMAL=normalize(NORMAL+vec3(.023*sin(spot.x*9.+TIME*3.),0.,.019*cos(r*8.-TIME*2.3)));
	EMISSION=water_tint.rgb*.035+vec3(.014,.019,.018)*ring;
}
