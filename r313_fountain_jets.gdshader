// SPDX-License-Identifier: GPL-3.0-only
shader_type spatial;
render_mode cull_disabled,blend_mix;
uniform vec4 tint:source_color=vec4(.78,.88,.86,.78);
void fragment(){
	float x=UV.x;
	float y=UV.y;
	float taper=smoothstep(.02,.15,y)*(1.-smoothstep(.83,1.,y));
	float core=1.-smoothstep(.11,.5,abs(x-.5));
	float gleam=.30+.70*pow(.5+.5*sin(y*57.-TIME*8.),2.);
	ALBEDO=mix(tint.rgb,vec3(.97,.99,.97),gleam*.37);
	EMISSION=tint.rgb*(.12+.19*gleam);
	ALPHA=tint.a*core*taper*(.50+.44*gleam);
	ROUGHNESS=.62;
}
