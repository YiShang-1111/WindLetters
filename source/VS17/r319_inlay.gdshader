shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// elapsed time, approach weight, travel direction, local night.
uniform vec4 tide=vec4(0.,0.,-1.,0.);
varying vec3 p;
uniform vec4 street_air=vec4(0.);
void vertex(){
	vec3 flow=transpose(mat3(MODEL_MATRIX))*vec3(street_air.x,0.,street_air.y);

	p=VERTEX;
	if(UV.x>1.5 && UV.x<2.5){
		float free_end=clamp((16.62-p.y)/8.15,0.,1.);
		float side=sign(p.z);
		float pulse=street_air.z*cos(p.y*1.2)+street_air.w*sin(p.y*1.2);
		float strength=min(1.,length(flow)*.27);
		VERTEX.z+=side*free_end*strength*(.11+.071*pulse+.034*max(0.,side*flow.z));
		VERTEX.x+=free_end*free_end*flow.x*(.117+.021*pulse);
		VERTEX.y+=.031*strength*free_end*free_end;
	}
}
float hash21(vec2 p0){
	vec3 q=fract(p0.xyx*vec3(.1031,.11369,.13787));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec3 col=COLOR.rgb;
	float night=tide.w;
	float g=UV.y;
	float surface=UV.x;
	float grain=.016*sin(p.y*6.51+2.7*p.x+.72*sin(p.z*2.+p.x*5.1))+.008*sin(p.x*8.+p.y*8.74+p.z*7.);
	float arch=abs(p.z);
	vec2 grad=max(vec2(.002),fwidth(UV2));
	float wave0=fract(tide.x*.5-p.z*tide.z/14.8-max(p.y-3.,0.)*.033);
	float flare=pow(max(.0,1.-2.*abs(wave0-.5)),2.);
	float strength=tide.y*(.25+.75*flare);
	if(surface>.5 && surface<1.5){
		vec2 uv=UV2/vec2(1.95,.759);
		uv.x+=floor(uv.y)*.5+.12*sin(floor(uv.y)*1.34);
		vec2 grid=fract(uv);
		vec2 dist=min(grid,1.-grid)*vec2(1.95,.759);
		vec2 lines=(1.-smoothstep(vec2(.014)-grad*.5,vec2(.014)+grad*.5,dist))*min(vec2(1.),.033/grad);
		grain+=.068*(hash21(floor(uv))-.5)-.27*max(lines.x,lines.y);
		grain-=.06*max(0.,1.-abs(p.y-3.1)*2.);
	}
	if(surface>1.5 && surface<2.5)grain+=.088*sin(p.x*7.12+p.y*1.2+3.14159265*tide.x);
	if(surface>3.5 && surface<4.5)grain+=.067*sin(p.z*2.4+2.*sin(p.x*1.5+p.y*2.));
	col*=1.+grain;
	if(!OUTPUT_IS_SRGB)col=pow(max(col,vec3(0.)),vec3(2.2));
	ALBEDO=col*(.995-.19*g);
	vec3 glow=col*(.058+g*(.142+.686*night));
	if(surface>2.5 && surface<3.5){
		glow+=vec3(1.,.606,.193)*night*g*.78;
	}
	if(surface>5.5){
		vec3 pearl=vec3(.39,.98,.82);
		glow+=pearl*strength*(surface>6.5?1.54:.78)*g;
		glow+=vec3(.20,.60,.56)*night*.19*g;
	}
	// Painted spill: no extra dynamic light budget, never changes the avatar.
	vec3 delta=abs(p)-vec3(6.571,4.63,(p.z>0.?6.598:4.798));
	float spill=max(0.,1.-dot(delta,delta)*.097);
	glow+=vec3(1.,.665,.282)*spill*spill*night*.39;
	EMISSION=glow;
	ROUGHNESS=.889;
}
