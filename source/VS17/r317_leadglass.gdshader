shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

// The marks are recessed reliefs under a common veneer. Use the same optical
// streak over the entire case, instead of one alpha-sorted quad per bottle.
varying vec3 local;
varying vec2 glint_dir;
void vertex() {
	local = VERTEX;
	float phase = MODEL_MATRIX[3].z * 0.031;
	VERTEX.x += UV2.x * (0.023*sin(TIME*1.38+phase)+0.007*sin(TIME*2.17-phase));
	vec3 f = normalize(mat3(MODELVIEW_MATRIX) * vec3(0.,0.,1.));
	glint_dir = vec2(f.x, f.y);
}
float vein(vec2 p) {
	vec2 f = fract(p);
	vec2 i = floor(p);
	f *= f*(3.-2.*f);
	vec4 h = vec4(0.,1.,79.,80.) + i.x + i.y*79.;
	vec4 t = fract(sin(h)*438.523);
	return mix(mix(t.x,t.y,f.x), mix(t.z,t.w,f.x),f.y);
}
void fragment(){
	vec3 tint=COLOR.rgb;
	float wash = (vein(local.xy*vec2(4.2,2.1)+local.z)-.5)*.065;
	float tooth = (vein(local.xy*vec2(29.,56.))-.5)*.052;
	tint*=1.+wash+tooth;
	if(!OUTPUT_IS_SRGB){tint=pow(max(tint,vec3(0.0)),vec3(2.2));}
	float k = UV.x;
	float enamel = UV.y;
	vec3 shine=vec3(0.);
	if(k>.5) {
		float line = fract(.265*local.x-.129*local.y + .29*glint_dir.x+.125*glint_dir.y+1.10);
		float wide = 1.-smoothstep(.04,.12,abs(line-.47));
		float thread = 1.-smoothstep(.004,.012,abs(line-.633));
		float rim = smoothstep(.10,.96,abs(glint_dir.x));
		shine = vec3(.68,.83,1.)*(.024+.041*rim+.066*wide+.071*thread);
	}
	float embers=.075 + .26*k + .195*enamel;
	ALBEDO=tint*(1.-.21*k-.12*enamel);
	EMISSION=tint*embers+shine;
	ROUGHNESS=.86;
}
