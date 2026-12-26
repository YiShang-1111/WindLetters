shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
void vertex(){
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
 MODELVIEW_MATRIX[0].xyz*=length(MODEL_MATRIX[0].xyz);
 MODELVIEW_MATRIX[1].xyz*=length(MODEL_MATRIX[1].xyz);
}
void fragment(){
 vec2 p=UV-.5;
 float d=length(p)+.034*sin(p.x*15.+TIME)*cos(p.y*13.-TIME);
 ALBEDO=COLOR.rgb;
 ALPHA=COLOR.a*.51*(1.-smoothstep(.083,.48,d));
}
