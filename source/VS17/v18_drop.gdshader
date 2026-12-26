shader_type spatial;
render_mode blend_mix,cull_back,depth_draw_never,unshaded;
varying vec3 world_n;
varying vec4 tint;
uniform vec3 spray_sun=vec3(-.37,.83,-.41);
uniform vec3 spray_light=vec3(1.);

void vertex() {
	world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	tint=INSTANCE_CUSTOM;
}

void fragment() {
	vec3 n=normalize(world_n);
	vec3 sight=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
	vec3 flash=normalize(spray_sun+sight);
	float highlight=pow(max(0.,dot(n,flash)),15.);
	float rim=pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),2.15);
	vec3 sky=vec3(.47,.78,.88);
	vec3 lit=vec3(.91,.99,1.);
	vec3 paint=mix(sky,lit,clamp(.28+.48*highlight+.40*rim+.19*tint.x+.09*n.y,0.,1.));
	paint*=spray_light;
	ALBEDO=OUTPUT_IS_SRGB?paint:pow(paint,vec3(2.2));
	ALPHA=clamp((.54+.32*tint.x+.27*highlight+.31*rim)*tint.z,.0,.985);
}
