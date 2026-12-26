shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// One opaque, shared hand-painted facade and roof atlas. Its fourth channel is the dusk window mask.
uniform sampler2D pigment:filter_linear_mipmap,repeat_disable;
uniform float evening=0.;
uniform float breeze=0.;
varying vec3 wp;
void vertex() {
    wp=VERTEX;
    if (UV.x==10. || UV.x==30.) {
        float wind=sin(wp.x*.96+wp.z*.87+wp.y*.71+breeze*1.62);
        VERTEX.x+=wind*(UV.x==10.?.025:.067);
        VERTEX.y+=.013*cos(wp.x*1.17+wp.z+breeze*1.2);
    }
}
void fragment() {
    float k=floor(UV.x+.5);
    float cell=floor(UV.y+.5);
    vec2 st=UV2;
    vec3 c=COLOR.rgb;
    vec3 em=vec3(.0);
    if(k==5.||k==17.){cell=12.;st*=vec2(.29,.26);}
    else if(k==16.){cell=11.;st*=vec2(.176,.285);}
    else if(k==30.){cell=14.;}
    vec2 td=vec2(mod(cell,4.),floor(cell*.25));
    vec2 texel=(td+.006+.988*fract(st))*.25;
    float lod=clamp(log2(max(.1,max(length(dFdx(st)),length(dFdy(st)))*229.)),0.,6.);
    if(k==20.||k==16.||k==17.||k==5.||k==30.){
        vec4 wash=textureLod(pigment,texel,lod);
        c*=wash.rgb;
        if(k==20.){
            float glow=evening*wash.a;
            em+=vec3(.78,.504,.174)*glow;
        }else if(k==16.){
            // Stone bands follow the graded bank and the high-water datum, independent of roof heights.
            float head=UV.y-wp.y;
            float ledge=min(abs(head-.19),abs(wp.y-1.83)*1.52);
            float groove=min(abs(head-.40),abs(wp.y-1.67)*1.52);
            float fade=1.-smoothstep(4.2,6.,lod);
            c*=1.-.34*(1.-smoothstep(.055,.122,groove))*fade;
            c=mix(c,vec3(.929,.843,.693),.83*(1.-smoothstep(.11,.17,ledge))*fade);
            c*=.97+.03*smoothstep(0.,.424,head);
            float shade=.83+.25*sin(wp.x*1.25+wp.z*1.87);
            c*=mix(vec3(.433,.611,.646),vec3(1.),smoothstep(.06,shade+.81,wp.y));
            c+=vec3(.028,.077,.068)*pow(max(cos(wp.x*1.85+wp.z+wp.y*3.47+breeze*1.8+sin(wp.z*3.28+breeze)),0.),3.)*(1.-smoothstep(.0,1.74,wp.y));
        }else if(k==17.){
            float margin=UV.y*.5-abs(UV2.x);
            c*=.84+.16*smoothstep(.17,.27,margin);
        }
    }else if (k==21.){
        float rib=fract(UV2.x*1.73);
        c=mix(c,vec3(.933,.866,.714),smoothstep(.64,.696,rib));
        c=mix(vec3(.884,.634,.315),c,smoothstep(.01,.03,UV2.y));
    }else if(k==11.){
        em=evening*vec3(.88,.532,.193);
    }
    vec3 al=c*.88;
    vec3 lit=c*vec3(.133,.150,.181)*(1.-.80*evening)+em;
    ALBEDO=OUTPUT_IS_SRGB ? al : pow(max(al,vec3(.0001)),vec3(2.2));
    EMISSION=OUTPUT_IS_SRGB ? lit : pow(max(lit,vec3(.0001)),vec3(2.2));
    ROUGHNESS=.891;
}
