shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform float breeze = 0.;
uniform float evening = 0.;
varying vec3 world;
varying vec3 pigment;
varying vec2 type_and_tone;
float grain(vec2 p){
	vec3 k=fract(vec3(p.xyx)*.1031);
	k+=dot(k,k.yzx+33.33);
	return fract((k.x+k.y)*k.z);
}
void vertex(){
	world=VERTEX;
	float word=UV2.x;
	pigment=mod(floor(word/vec3(65536.,256.,1.)),256.)/255.;
	float k=floor(UV2.y+.02);
	type_and_tone=vec2(k,(UV2.y-k)*1.265823);
	if(k==10.||k==11.){
		float f=(1.-UV.y)*(k==11.?.051:.024);
		VERTEX.x+=sin(world.z*1.47+world.x*.8+world.y*2.+breeze*1.88)*f;
		VERTEX.y+=cos(world.y+world.z*1.18+breeze)*f*.38;
	}
}
float strip(float d,float w,float aa){
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}
void fragment(){
	float k=floor(type_and_tone.x+.5);
	float tone=type_and_tone.y;
	vec3 c=pigment;
	vec3 lamp=vec3(0.);
	vec2 p=UV;
	vec2 dx=fwidth(p);
	float spread=max(dx.x,dx.y);
	float small=1.-smoothstep(.027,.152,spread);
	float wash=sin(world.y*1.47+world.x*1.58+cos(world.z*1.48))+cos(world.z*2.04+world.y*.83+sin(world.x));
	float stroke=.014*wash;
	if(k==1.){
		// Limewash with darker edges just behind the dressed stone.
		stroke=.021*wash+.015*sin(p.y*5.2+p.x*.61)*small;
		stroke-=.09*(1.-smoothstep(.34,2.15,p.y));
	}else if(k==2.||k==4.||k>=13.){
		float roof=(k==4.)?1.:0.;
		vec2 rate=k==4.?vec2(3.42,3.96):(k==13.?vec2(1.79,2.81):(k==14.?vec2(1.14,1.83):(k==15.?vec2(.78,1.68):vec2(1.6,2.06))));
		vec2 q=p*rate;
		q.x+=.5*mod(floor(q.y),2.);
		vec2 uv=fract(q);
		float aa=clamp(max(dx.x*rate.x,dx.y*rate.y),.002,.23);
		float slat=smoothstep(.462-aa,.49+aa,max(abs(uv.x-.5),abs(uv.y-.5)));
		float tone_v=grain(floor(q))-.5;
		float fade=1.-smoothstep(.062,.42,max(dx.x*rate.x,dx.y*rate.y));
		stroke+=fade*(tone_v*(k==15.?.19:.129)+.09*(uv.y-.5)-slat*.19+roof*.044*sin(uv.x*6.28));
		if(k==15.)c=mix(c,vec3(.27,.41,.35),.46*(1.-smoothstep(.28,1.62,world.y+.29*wash)));
	}else if(k==3.){
		stroke+=.065*small*sin(p.y*34.+cos(p.x*4.+p.y*5.));
	}else if(k==5.||k==6.){
		float pane=strip(p.x-.5,.024,dx.x)+strip(p.y-.65,.019,dx.y);
		if(k==6.)pane+=strip(p.y-.313,.012,dx.y)+strip(p.x-.246,.012,dx.x)+strip(p.x-.754,.012,dx.x);
		float trim=max(abs(p.x-.5),abs(p.y-.5));
		pane=clamp(pane+smoothstep(.443-spread,.465+spread,trim),0.,1.);
		float inside=1.-pane;
		float ray=smoothstep(.6,.68,fract(p.y*.89+p.x*.52));
		float drape=smoothstep(.269,.327,abs(p.x-.5)+.10*sin(p.y*5.14+p.x*.82));
		c=mix(c*(.77+.28*p.y+.124*ray),vec3(.79,.68,.52),drape*(.32+.3*tone));
		c=mix(c,vec3(.81,.755,.64),pane);
		lamp=inside*(vec3(.088,.147,.19)*(.77+.56*ray)*(1.-evening)+vec3(.947,.518,.218)*tone*evening*(.924-.21*drape));
	}else if(k==7.){
		vec2 leaf=vec2(fract(p.x*2.),p.y);
		float d=max(abs(leaf.x-.5),abs(leaf.y-.5));
		float inset=max(abs(leaf.x-.5),abs(fract(leaf.y*2.)-.5));
		stroke+=small*(.052*sin(p.x*61.+sin(p.y*7.)*.887)+.098*strip(inset-.369,.033,spread)-.186*strip(inset-.322,.023,spread));
		stroke-=.29*strip(d-.489,.028,spread);
	}else if(k==8.){
		stroke+=.096*sin(p.y*71.2)*small;
		stroke-=.22*strip(abs(p.x-.5)-.395,.041,dx.x);
	}else if(k==9.){
		lamp=c*(.47+evening*1.21);
	}else if(k==10.){
		lamp=c*.061;
	}else if(k==11.){
		float border=max(abs(p.x-.5),abs(p.y-.5));
		c=mix(c,vec3(.972,.795,.46),strip(border-.403,.022,spread));
		if(tone<.8){
			float d=abs(p.x-.5)+abs(p.y-.5)*1.18;
			c=mix(c,vec3(.987,.875,.62),strip(d-.229,.046,spread));
		}
		stroke+=.087*sin(p.x*19.2);
	}else if(k==12.){
		float count=floor(tone*8.)*2.+1.;
		c=mix(c,vec3(.96,.867,.715),smoothstep(.466-dx.x*count,.555+dx.x*count,fract(p.x*(count+1.)*.5)));
	}
	c*=1.+stroke;
	if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(0.)),vec3(2.2));
	ALBEDO=c*(k==1.?.806:(k>=13.?.823:.908));
	ROUGHNESS=.95;
	EMISSION=c*vec3(.172,.184,.219)*(1.-.704*evening)+lamp;
}
