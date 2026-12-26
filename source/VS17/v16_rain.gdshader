shader_type spatial;
render_mode blend_mix,unshaded,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
uniform vec3 traveller;
uniform float wet=0.;
uniform float clock_source=0.;
uniform float glow=1.;
varying float fade;
float jumble(float i){ return fract(sin(i*21.731+9.79)*3743.713); }
void vertex(){
	float id=float(INSTANCE_ID)+1.;
	vec3 size=vec3(38.,34.,38.);
	vec3 random=vec3(jumble(id+.1),jumble(id+71.9),jumble(id+191.7));
	float speed=12.+random.y*6.;
	vec3 world=traveller+mod(random*size-vec3(-3.3,speed,1.2)*clock_source-traveller+size*.5,size)-size*.5;
	vec3 camera_right=INV_VIEW_MATRIX[0].xyz;
	vec3 camera_up=INV_VIEW_MATRIX[1].xyz;
	vec3 down=normalize(vec3(3.3,-speed,-1.2));
	vec3 cam_facing=normalize(CAMERA_POSITION_WORLD-world);
	vec3 right=normalize(cross(down,cam_facing)+camera_right*.034);
	vec3 pos=world+right*VERTEX.x*(.026+.026*random.z)+down*VERTEX.y*(.50+.43*random.y);
	float d=length(world-CAMERA_POSITION_WORLD);
	fade=(1.-smoothstep(14.,23.,d))*smoothstep(.75,3.,d)*(1.-smoothstep(89.,142.,world.y))*.88;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos,1.);
}
void fragment(){
	float streak=(1.-smoothstep(.13,.5,abs(UV.x-.5)))*smoothstep(.0,.24,UV.y)*(1.-smoothstep(.27,1.,UV.y));
	vec3 rgb=mix(vec3(.39,.57,.72),vec3(.77,.82,.86),glow);
	ALBEDO=OUTPUT_IS_SRGB?rgb:pow(rgb,vec3(2.2));
	ALPHA=streak*fade*wet*.52;
}
