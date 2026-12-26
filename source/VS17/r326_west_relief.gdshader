shader_type spatial;
render_mode diffuse_lambert, cull_disabled, specular_disabled;
uniform float evening=0.;
varying vec3 place;
void vertex(){place=VERTEX;}
void fragment(){
    vec3 col=COLOR.rgb;
    float kind=round(COLOR.a*255.);
    vec3 light=vec3(0.);
    if(kind==1.){
        float p=fract(place.y*7.7);
        float trim=smoothstep(.01,.16,p)*(1.-smoothstep(.865,.995,p));
        float alias=1.-smoothstep(.042,.141,fwidth(place.y));
        col*=1.-alias*(.29*(1.-trim)-.132*p);
    }else if(kind==3.){
        col=mix(col*vec3(.69,.726,.81),col*vec3(1.29,1.24,1.25),max(0.,NORMAL.y*.56+.28));
        light=evening*vec3(.86,.522,.203);
    }
    vec3 al=col*.861;
    vec3 lit=col*vec3(.153,.169,.2)*(1.-.81*evening)+light;
    ALBEDO=OUTPUT_IS_SRGB ? al : pow(max(al,vec3(.0001)),vec3(2.2));
    EMISSION=OUTPUT_IS_SRGB ? lit : pow(max(lit,vec3(.0001)),vec3(2.2));
    ROUGHNESS=.913;
}
