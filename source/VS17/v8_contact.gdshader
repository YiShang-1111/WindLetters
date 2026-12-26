shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float opacity : hint_range(0.0, 0.5) = 0.0;
void fragment() {
	vec2 p=UV*2.0-1.0;
	float radius=length(p);
	float penumbra=(1.0-smoothstep(.14,1.0,radius))*.64+(1.0-smoothstep(.04,.49,radius))*.36;
	ALBEDO=vec3(.072,.088,.120);
	ALPHA=opacity*penumbra;
}
