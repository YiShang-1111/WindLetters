shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform vec2 phase = vec2(0.);
uniform float age = 6.8;
varying vec3 p;

// Time is driven by the actual simulation, not the renderer. Hide the map
// and the paper wings will be at precisely the fold where the player left.
uniform vec4 street_air=vec4(0.);
void vertex(){
	vec3 flow=transpose(mat3(MODEL_MATRIX))*vec3(street_air.x,0.,street_air.y);
	// Cloth and all four appliques share the same pinned shear.
	if (UV.x>8.5 && UV.x<10.5) {
		float loose=clamp((17.10346-VERTEX.y)/1.635,0.,1.);
		float flutter=street_air.z*sign(VERTEX.x)+street_air.w*sign(VERTEX.z)*.47;
		VERTEX.xz+=flow.xz*loose*(.076+.017*flutter);
		VERTEX.y+=loose*.004*dot(flow,flow);
	}

	p=VERTEX;
	if (abs(UV.x-4.)<.4) {
		VERTEX.x+=.077*UV.y*sin(phase.x*3.2+VERTEX.z+VERTEX.x*.84);
		VERTEX.z+=.048*UV.y*cos(phase.x*4.2+VERTEX.y);
	}
	if (abs(UV.x-7.)<.4) {
		float flap=sin(phase.x*8.2+UV.y*5.8)*.40+.26;
		float x=abs(VERTEX.x);
		VERTEX.y+=max(x-.10,0.)*flap;
	}
}
float seed(vec2 g){
	vec3 r=fract(g.xyx*vec3(.1031,.11369,.13787));
	r+=dot(r,r.yzx+19.19);
	return fract((r.x+r.y)*r.z);
}
float stripe(float halfspan,float delta,float aa){
	return (1.-smoothstep(halfspan-aa*.53,halfspan+aa*.53,abs(delta)))*min(1.,2.*halfspan/aa);
}
void fragment(){
	float k=UV.x>8.5 ? (UV.x>9.5 ? 8. : 0.) : UV.x;
	vec3 c=COLOR.rgb;
	float t=phase.x, n=phase.y;
	float wall=1.-step(.4,abs(k-1.));
	float vault=1.-step(.4,abs(k-2.));
	float pier=1.-step(.4,abs(k-3.));
	float lamp=1.-step(.4,abs(k-5.));
	float floorstone=1.-step(.4,abs(k-6.));
	float bird=1.-step(.4,abs(k-7.));
	float gild=1.-step(.4,abs(k-8.));
	float cut=wall+vault+pier+floorstone;
	vec2 pt=mix(vec2(mix(p.x,p.z,pier),p.y),p.xz,vault+floorstone);
	vec2 aa=max(vec2(.001),fwidth(pt));
	vec2 brick=vec2(1.23,.536)+vec2(.20,.14)*vault+vec2(-.26,-.12)*floorstone;
	vec2 tile=pt/brick;
	tile.x+=floor(tile.y)*.5+.099*sin(floor(tile.y)*2.61);
	vec2 edge=brick*(.5-abs(fract(tile)-.5));
	float stone_mask=1.-smoothstep(.068,.272,max(aa.x,aa.y));
	float joint=max(stripe(.014,edge.x,aa.x),stripe(.014,edge.y,aa.y));
	float splotch=sin(p.z*1.56+p.x*3.19+sin(p.x*4.31-p.z*.918))+cos(p.x*2.13+sin(p.z*5.7)+p.y*2.42)*.9;
	c*=1.+cut*((seed(floor(tile))-.5)*.119*stone_mask-.221*joint*stone_mask+.018*splotch);
	float pulse=0.;
	if(floorstone>.5){
		float lateral=abs(p.z);
		float lane=smoothstep(8.04,8.07,lateral)-smoothstep(8.70,8.73,lateral);
		c=mix(c,c*vec3(.45,.61,.68),lane);
		float fillet=stripe(.044,lateral-7.93,aa.y)+stripe(.052,lateral-8.874,aa.y);
		float stamp=stripe(.04,abs(fract(p.x*.50+.5)-.5)*2.+abs(lateral-8.374)*1.4-.292,max(aa.x,aa.y));
		c=mix(c,vec3(.862,.670,.380),min(1.,fillet+stamp*lane));
		float ring=length(p.xz);
		float border=(1.-smoothstep(.422,.45,abs(ring-4.266)));
		float compass=(1.-smoothstep(.09,.17,abs(ring-4.86)));
		c=mix(c,vec3(.29,.434,.47)*(.92+.06*splotch),max(border,compass)*.82);
		c=mix(c,vec3(.886,.659,.366),stripe(.052,ring-4.264,max(aa.x,aa.y)));
		pulse=exp(-pow(abs(ring+2.-age*8.)*.87,2.));
	}
	float water=(1.-bird)*(1.-smoothstep(.09,3.42,p.y));
	c*=mix(vec3(1.),vec3(.47,.71,.74),water);
	float interference=sin(p.x*2.1+t*2.3+cos(p.z*1.73+t*1.3))+sin(p.z*2.21-t*2.4+sin(p.x*3.11+t*2.78))+sin(p.y*1.8+p.x*2.27+t*1.53);
	float reflected=pow(max(0.,1.-abs(interference)*.817),3.);
	if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(0.)),vec3(2.2));
	ALBEDO=c;
	vec3 light=c*(.05+.049*(wall+pier)+.135*vault+.184*bird);
	light+=vec3(.437,.766,.784)*(.073+.095*reflected+.018*splotch)*max(vault,water);
	light+=vec3(1.,.593,.26)*lamp*(.21+.93*n)*UV.y;
	light+=vec3(.97,.70,.286)*(pulse*.145+bird*.138+gild*(.101+n*.103+.386*exp(-pow(abs(age-1.35),2.))));
	EMISSION=light;
	ROUGHNESS=.917-.181*gild-.25*water;
}
