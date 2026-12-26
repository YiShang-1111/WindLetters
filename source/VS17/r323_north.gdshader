shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform float phase = 0.;
uniform float dusk = 0.;
varying vec3 city;
void vertex(){
	city=VERTEX;
	if(UV2.x==3.){
		float free_edge=1.-UV.y;
		VERTEX.x+=.055*free_edge*sin(phase*1.75+city.y*1.37+city.z*.32);
		VERTEX.z+=.076*free_edge*sin(phase*1.5+city.x+city.y*1.75);
	}
}
float hash(vec2 p){
	vec3 b=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	b+=dot(b,b.yzx+33.33);
	return fract((b.x+b.y)*b.z);
}
float edge(float x,float r,float a){
	return 1.-smoothstep(r-a,r+a,abs(x));
}
float star(vec2 p,float r){
	float a=atan(p.y,p.x);
	return 1.-smoothstep(.94,1.04,length(p)/(r*(.61+.39*pow(.5+.5*cos(a*8.),2.))));
}
void fragment(){
	vec3 c=COLOR.rgb;
	float k=floor(UV2.x+.5);
	vec3 add=vec3(0.);
	vec3 pale=vec3(.933,.875,.751);
	vec3 brass=vec3(.93,.71,.424);
	vec3 ink=vec3(.168,.205,.297);
	vec2 p=UV;
	vec2 fw=fwidth(p);
	float px=max(max(fw.x,fw.y),.001);
	float aa=min(.047,px*.55);
	float fine=1.-smoothstep(.014,.081,px);
	float wash=.021*sin(city.x*1.8+cos(city.y*2.1)+city.z*2.1)+.017*cos(city.z*.71+city.x*.51+city.y*1.65);
	if(k==1. || k==6.){
		float x=2.*p.x-1.;
		vec2 q=vec2(x,max(0.,(p.y-.688)*3.71));
		float radius=length(q);
		float sash=smoothstep(.797-aa,.806+aa,radius);
		float fields=max(edge(abs(x)-.39,.018,aa),edge(x,.034,aa));
		float rl=abs(fract(p.y*4.30+.08)-.5);
		float arch=1.-smoothstep(.68,.693,p.y);
		float panes=max(fields,edge(rl,.028,aa*3.))*arch;
		float spokes=sin(atan(q.y+.0001,x)*6.);
		panes=max(panes,edge(spokes,.103,aa*6.)*(1.-arch));
		vec3 glass=c*(.73+p.y*.52)+vec3(.07,.116,.15)*smoothstep(.49,.62,fract(.39*x+.75*p.y));
		if(k==6.){
			glass=c*.584;
			vec2 a=vec2(p.x*6.,p.y*17.);
			a.x+=mod(floor(a.y),2.)*.5;
			// The retaining walls have a fired-tile mural: the distant peaks, harbour and waves.
			float world_u=city.x*.58+city.z*.37;
			float contour=.421+.094*sin(world_u)+.034*sin(2.67*world_u+1.77);
			float nearline=.336+.079*sin(1.418*world_u+2.944)+.027*sin(6.21*world_u);
			vec3 base_tint=mix(c,vec3(.69,.754,.795),.392);
			vec3 ridges=mix(c*.642,base_tint,1.-smoothstep(contour-.006,contour+.006,p.y));
			ridges=mix(ridges,c*.97,1.-smoothstep(nearline-.003,nearline+.003,p.y));
			float water=edge(p.y-.225+.019*sin(world_u*1.813),.011,.008)+
			            edge(p.y-.168+.021*sin(world_u*2.614+1.703),.006,.007);
			glass=mix(ridges,brass,water*.767);
			glass*=.914+.136*hash(floor(a));
			panes=.27*max(edge(abs(x)-.57,.017,aa),edge(p.y-.18,.007,aa));
		}else{
			glass*=.74+.18*smoothstep(.006,.44,p.y);
			add+=vec3(.98,.521,.174)*dusk*UV2.y*(1.-sash)*(1.-panes*fine);
			add+=vec3(.048,.098,.148)*(1.-dusk)*(1.-sash);
		}
		c=mix(glass,pale,panes*.907*fine);
		vec3 mould=pale*(.902-.31*edge(radius-.844,.034,aa)-.28*edge(radius-.975,.021,aa));
		mould=mix(mould,brass,edge(radius-.924,.018,aa)*fine);
		c=mix(c,mould,sash);
	}else if(k==2.||k==5.){
		
		vec2 tile=k==2.?p*vec2(2.7,3.26):vec2(city.x+city.z,city.y)*vec2(.94,1.87);
		if(k==5.&&abs(dot(NORMAL,VIEW_MATRIX[1].xyz))>.894){tile=city.xz*vec2(.98,1.47);}
		vec2 dx=fwidth(tile);
		float fade=1.-smoothstep(.19,.87,max(dx.x,dx.y));
		tile.x+=mod(floor(tile.y),2.)*.5;
		vec2 f=fract(tile)-.5;
		float g=.5-max(abs(f.x),abs(f.y));
		float line=1.-smoothstep(.004,.047+min(.08,max(dx.x,dx.y)*.39),g);
		c*=1.+fade*((hash(floor(tile))-.5)*.142-.19*line+f.y*(k==2.?.192:.047));
		if(k==5.)c*=.927-.135*(1.-UV.y);
	}else if(k==3.){
		vec2 q=vec2(p.x-.5,(p.y-.62)*2.28);
		float r=length(q);
		float b=max(edge(abs(q.x)-.441,.022,aa),edge(p.y-.084,.009,aa));
		float rose=max(star(q,.282),edge(r-.315,.013,aa));
		float trail=edge(q.x,.012,aa)*(1.-smoothstep(.23,.37,p.y));
		c=mix(c,brass,max(rose,max(b,trail)));
		c*=.948+.071*sin(city.x*7.+city.y+city.z*7.);
	}else if(k==4.){
		vec2 q=vec2(abs(p.x-.5),p.y);
		vec2 j=abs(fract(q*vec2(2.,3.))-.5);
		float inset=max(j.x,j.y);
		c*=.777+smoothstep(.34,.44,inset)*.43;
		c=mix(c,brass,edge(inset-.331,.019,aa));
		c=mix(c,brass,edge(q.x-.02,.013,aa));
		c=mix(c,pale,star(vec2((q.x-.25)*1.1,q.y-.49),.11));
	}else if(k==7.){
		add=vec3(1.,.605,.21)*(.35+1.16*dusk);
	}
	c*=1.+wash;
	if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(0.)),vec3(2.2));
	ALBEDO=.836*c;
	EMISSION=c*vec3(.128,.151,.19)*(1.-.58*dusk)+add;
	ROUGHNESS=.932;
}
