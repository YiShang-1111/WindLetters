shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// Clock follows R3.20 so moving reflections and herbs stop with the map.
uniform vec2 phase = vec2(0.);
varying vec3 p;
varying vec2 br;
void vertex() {
	p=VERTEX;
	vec2 local=p.xz-vec2(-377.701,51.969);
	br=vec2(dot(local,vec2(.99477,-.10210)),dot(local,vec2(.10210,.99477)));
	if(abs(UV.x-4.)<.5){
		VERTEX.z+=UV.y*.061*sin(5.*phase.x+p.x*1.45+p.y*1.91);
		VERTEX.x+=UV.y*.049*cos(4.*phase.x+.91*p.z);
	}
}
float fleck(vec2 p0){
	vec3 p3=fract(p0.xyx*vec3(.11127,.10718,.12306)); 
	p3+=dot(p3,p3.yzx+25.18);
	return fract((p3.x+p3.y)*p3.z);
}
void fragment(){
	float k=UV.x;
	vec3 c=COLOR.rgb;
	float turn=phase.x, night=phase.y;
	float wall=1.-step(.45,abs(k-1.));
	float vault=1.-step(.45,abs(k-2.));
	float pane=1.-step(.45,abs(k-3.));
	float foliage=1.-step(.45,abs(k-4.));
	float lantern=1.-step(.45,abs(k-5.));
	float deck=1.-step(.45,abs(k-6.));
	float cut=wall+vault+deck;
	vec2 st=mix(vec2(p.z+.195*p.x,p.y),br,vault+deck);
	if(wall>.5 && abs(br.y)<5.076 && abs(br.x)<13.02 && p.y>4.03)st.x=br.x;
	vec2 scale=vec2(1.28,.541)+vec2(.34,.167)*vault-vec2(.32,.081)*deck;
	vec2 aa=max(vec2(.002),fwidth(st));
	vec2 grid=st/scale;
	grid.x+=floor(grid.y)*.5+.094*sin(floor(grid.y)*2.14);
	vec2 edge=(.5-abs(fract(grid)-.5))*scale;
	vec2 joints=(1.-smoothstep(.016-aa*.61,.016+aa*.61,edge))*min(vec2(1.),.032/aa);
	float grain=sin(p.y*7.67+p.z*1.88+p.x*3.41)+.72*cos(p.z*6.06+sin(p.y*4.)+p.x);
	float field=1.-smoothstep(.064,.4,max(aa.x,aa.y));
	float wear=(fleck(floor(grid))-.5)*.111*field;
	c*=1.+.015*grain+cut*(wear-.254*max(joints.x,joints.y));
	float wet=1.-smoothstep(.06,2.83,p.y);
	c*=mix(vec3(1.),vec3(.52,.765,.776),wet);
	float glimmer=sin(br.x*3.1+turn*4.+cos(br.y*2.71+turn*3.))+.63*sin(br.y*3.46-turn*5.+sin(br.x*4.19))+sin(br.x*1.17+br.y*2.78+turn*3.);
	float lines=pow(max(0.,1.-abs(glimmer)*.884),3.);
	float surface=1.-smoothstep(1.15,5.1,p.y);
	if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(0.)),vec3(2.2));
	ALBEDO=c;
	vec3 pale=vec3(.49,.80,.81)*(1.-.64*night);
	vec3 light=c*(.061+.052*wall+.064*foliage+.075*pane+.093*vault);
	light+=pale*(.07+.147*lines+.019*glimmer)*max(vault,surface*(1.-.64*lantern));
	light+=vec3(1.,.597,.212)*UV.y*(pane*night*.946+lantern*(.29+night*.82));
	light+=vec3(.55,.79,1.)*pane*.093;
	EMISSION=light;
	ROUGHNESS=.925-.32*pane-.14*wet;
}

