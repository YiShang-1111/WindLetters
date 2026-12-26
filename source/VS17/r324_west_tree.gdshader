shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// Rounded crown volumes carry cutout leaf sprays only on their outside rings.
// World-light side of the tree remains stable as the camera moves.
uniform sampler2D pigment:filter_linear_mipmap,repeat_disable;
uniform float evening=0.;
uniform float breeze=0.;
varying vec3 wp;
void vertex(){
    wp=VERTEX;
    if(UV.x>29.5){
        float wind=sin(wp.x*.96+wp.z*.87+wp.y*.71+breeze*1.62);
        VERTEX.x+=wind*(UV.x>30.5?.091:.043);
        VERTEX.y+=.014*cos(wp.x*1.17+wp.z+breeze*1.2);
    }
}
void fragment(){
    vec3 c=COLOR.rgb;
    float edge=1.;
    if (UV.x>29.5){
        vec4 wash=texture(pigment,(vec2(2.,3.)+.012+.976*clamp(UV2,vec2(0.),vec2(1.)))*.25);
        c*=wash.rgb;
        if(UV.x>30.5){
            edge=wash.a;
            c*=1.+.132*(UV2.y-.40);
        }
    }
    vec3 al=c*.41;
    vec3 sun=c*vec3(.66,.672,.647)*(1.-evening*.88);
    ALBEDO=OUTPUT_IS_SRGB?al:pow(max(al,vec3(.0001)),vec3(2.2));
    EMISSION=OUTPUT_IS_SRGB?sun:pow(max(sun,vec3(.0001)),vec3(2.2));
    ALPHA=edge;
    ALPHA_SCISSOR_THRESHOLD=.381;
    ROUGHNESS=.974;
}
