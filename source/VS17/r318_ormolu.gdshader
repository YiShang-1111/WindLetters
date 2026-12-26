shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// UV.x identifies an articulated page of the dial; UV.y marks enamel light.
// All four elevations share this material and a single two-uniform update.
uniform vec4 hands=vec4(0.);
uniform float night=0.;
varying vec3 stone;
void vertex(){
	stone=VERTEX;
	int group=int(floor(UV.x+.5));
	if(group>0 && group<5){
		float a=group==1 ? hands.x : (group==2 ? hands.y : (group==3 ? hands.z : hands.w));
		VERTEX.xy=mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)))*(VERTEX.xy-vec2(0.,26.2))+vec2(0.,26.2);
	}
	if(group==5){
		float cloth=clamp((12.81-VERTEX.y)/6.2,0.,1.);
		float t=hands.z*15.;
		VERTEX.z+=cloth*(.087+.052*sin(3.7*VERTEX.x+VERTEX.y*.84-t)+.017*cos(VERTEX.y*4.6+t*1.8));
		VERTEX.x+=cloth*cloth*.071*sin(t-1.29*VERTEX.y);
	}
}
void fragment(){
	vec3 c=COLOR.rgb;
	float brush=.017*sin(3.3*stone.x+10.2*stone.y+2.*sin(stone.y*7.));
	float sheen=pow(1.-abs(dot(NORMAL,VIEW)),2.);
	if(UV.x>4.5){brush+=.062*cos(stone.x*4.-stone.y*.84);}
	c*=1.+brush;
	if(!OUTPUT_IS_SRGB){c=pow(max(c,vec3(0.)),vec3(2.2));}
	float glow=clamp(UV.y,0.,1.);
	ALBEDO=c*(.98-.125*glow);
	EMISSION=c*(.048+glow*(.18+.675*night))+vec3(1.,.88,.62)*.06*sheen*glow;
	// Daylight fill keeps the fine gilt strokes readable under the eaves.
	if(abs(stone.x)<2.21 && stone.y>24.04 && stone.y<28.42) EMISSION+=c*glow*glow*(1.-night)*.375;
	ROUGHNESS=.82;
}
