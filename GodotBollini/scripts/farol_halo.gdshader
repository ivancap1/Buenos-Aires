shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;

uniform float noche = 0.0;
uniform float lluvia = 0.0;
varying float potencia;
varying vec3 punto;
float pulso_farol(vec2 xz) {
    float s = dot(xz,vec2(0.792,1.463));
    float t = TIME + 5.0*sin(s);
    return 1.0-0.9*smoothstep(1.31,1.79,sin(t*2.28)+sin(t*0.94))*smoothstep(-0.48,0.15,sin(t*31.9)+0.42*cos(t*61.3));
}

void vertex(){
    // Centros con expansión en la GPU. UV2.x negativo indica el derrame horizontal.
    vec2 offset=(UV-.5)*abs(UV2.x);
    vec3 centro=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    punto=centro;
    vec3 ojo=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
    potencia=noche*(1.-smoothstep(39.,88.,length(ojo)));
    // Si es de día o está fuera del alcance, no rasterizar el cuadrilátero.
    if (potencia<.0001) offset=vec2(0.);
    if (UV2.y>.5) potencia*=pulso_farol(centro.xz);
    if (UV2.x>0.) {
        ojo.xy+=offset;
        ojo.z+=.245;
    }else{
        punto.xz+=offset;
        ojo+=(VIEW_MATRIX*vec4(offset.x,0.,offset.y,0.)).xyz;
    }
    POSITION=PROJECTION_MATRIX*vec4(ojo,1.);
}
void fragment(){
    float r=2.*length(UV-.5);
    float f=max(0.,1.-r);
    if (UV2.x>0.) {
        ALBEDO=vec3(1.,.59,.19);
        ALPHA=potencia*f*f*(.19+.48*exp(-r*7.))*(1.+lluvia*.15);
    } else {
        float reflejo=0.;
        if(lluvia>0.) {
            vec2 a=punto.xz*13.;
            reflejo=sin(a.x+sin(a.y*.48))*sin(a.y+cos(a.x*.9));
        }
        ALBEDO=vec3(1.,.68,.30);
        ALPHA=potencia*.225*f*f*(1.+2.*r)*(1.+lluvia*(.2+.15*reflejo));
    }
    // Tramado sutil en la caída del resplandor para ocultar bandas de 8 bits.
    float ruido=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))))-.5;
    ALPHA=max(0.,ALPHA+ruido*min(.005,ALPHA*2.));
}
