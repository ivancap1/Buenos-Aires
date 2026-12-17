shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D opticas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float noche = 0.0;
uniform float lluvia = 0.0;
varying vec3 punto;
varying float potencia;
varying vec2 celda;
float pulso_farol(vec2 xz) {
    float s = dot(xz,vec2(0.792,1.463));
    float t = TIME + 5.0*sin(s);
    return 1.0-0.9*smoothstep(1.31,1.79,sin(t*2.28)+sin(t*0.94))*smoothstep(-0.48,0.15,sin(t*31.9)+0.42*cos(t*61.3));
}

void vertex(){
    punto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    potencia = noche;
    celda = vec2(0.0);
    if (UV2.x==1.0 && INSTANCE_CUSTOM.r > 0.5) {
        vec2 centro=(MODEL_MATRIX*vec4(UV2.y,0.,0.,1.)).xz;
        potencia *= pulso_farol(centro);
    }
    if (UV2.x>=2.0) {
        // Comparte desfase y duración con todo el cruce, con ejes opuestos.
        float mitad = 21.0 + mod(floor(INSTANCE_CUSTOM.r*255.+.5),6.);
        float t = mod(TIME+(INSTANCE_CUSTOM.r*2.+INSTANCE_CUSTOM.g)*mitad,mitad*2.);
        float vehiculo = t<1.4 ? 1. : t<mitad-4.4 ? 2. : t<mitad-1.4 ? 3. : 0.;
        float pie = (t>=mitad+1.4 && t<2.*mitad-7.8) ? 0. : 1.;
        if(t>=2.*mitad-7.8 && t<2.*mitad-3.8 && fract(t*1.6)<.44) pie=2.;
        celda=vec2(vehiculo,pie);
    }
}
void fragment(){
    vec3 c;
    if (UV2.x<0.5) {
        vec3 p=fract(floor(punto*154.)*vec3(.1031,.1030,.0973));
        p+=dot(p,p.yzx+33.33);
        float grano=fract((p.x+p.y)*p.z);
        float detalle=1.-smoothstep(.002,.009,length(fwidth(punto)));
        c=COLOR.rgb*mix(vec3(.98,.98,1.),vec3(.46,.51,.68),noche);
        c*=(1.+.064*(grano-.5)*detalle)*(1.-lluvia*.07);
    } else if (UV2.x<1.5) {
        vec2 texel = vec2(500.5,416.5)+UV*vec2(95.,191.);
        vec3 cristal=texture(opticas,texel/vec2(640.,624.)).rgb;
        c=cristal*mix(vec3(.76,.85,.93),vec3(.08,.10,.14),noche);
        c+=cristal*vec3(1.59,1.06,.59)*potencia;
    } else {
        vec2 texel = UV2.x<2.5 ? vec2(8.5+160.*celda.x,8.5)+UV*vec2(143.,395.) : vec2(8.5+160.*celda.y,416.5)+UV*vec2(143.,167.);
        c=texture(opticas,texel/vec2(640.,624.)).rgb;
        c*=mix(1.-noche*.57,1.22,smoothstep(.18,.68,max(c.r,c.g)));
    }
    ALBEDO=c;
}
