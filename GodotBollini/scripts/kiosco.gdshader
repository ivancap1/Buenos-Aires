shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float noche = 0.;
uniform float lluvia = 0.;
varying vec3 intensidad;
varying float sucursal;
varying float chapa;

void vertex(){
    vec2 lugar = MODEL_MATRIX[3].xz;
    float semilla = fract(dot(lugar,vec2(.1967,.0373)));
    sucursal = floor(semilla*4.0);
    float t = TIME + semilla*31.;
    float ancho = length(MODEL_MATRIX[2].xyz);
    float profundidad = length(MODEL_MATRIX[0].xyz);
    vec3 luz = vec3(1.01,1.007,.99);
    float altura = VERTEX.y;
    float fondo = VERTEX.x*profundidad;
    chapa = 0.;
    if (COLOR.a > .74) {
        // Evitar que la adaptación al tamaño del local aplaste al comerciante.
        // El anclaje del cuerpo cae en el hueco de la mesada, a 1,02 m del suelo.
        float hombro = smoothstep(1.01,1.48,altura);
        float aire = sin(t*2.04+.18*sin(t*1.27));
        float balanceo = (.018*sin(t*1.57)+.009*sin(t*.73))*hombro;
        vec3 v = VERTEX-vec3(1.06,0.,.36725);
        if (COLOR.a > .94) {
            // El vendedor saluda con la mirada cuando se acerca el jugador.
            vec3 ojo = -MODELVIEW_MATRIX[3].xyz;
            float acercamiento = 1.-smoothstep(2.0,7.2,length(ojo));
            float frontal = -dot(ojo,normalize(MODELVIEW_MATRIX[0].xyz));
            float lateral = dot(ojo,normalize(MODELVIEW_MATRIX[2].xyz))-.36725*ancho;
            float buscar = clamp(lateral/max(.5,frontal+.42),-.61,.61);
            float atento = acercamiento*smoothstep(-.34,.34,frontal);
            float seguir = .75*buscar*atento;
            float mirar = sin(t*1.17+.45*sin(t*1.9))*.145+sin(t*2.02)*.055;
            float girar = seguir+mirar*(1.-.77*atento);
            float asentir = .042*sin(t*2.16)+.091*smoothstep(.4,1.,sin(t*.97))-.028*atento;
            float cierre = clamp((sin(t*1.89+.37*sin(t*.91))-.978)/.022,0.,1.);
            float ceja = .0022*sin(t*1.99)+.0028*atento;
            float h = v.y-1.54+UV2.x*ceja-UV2.y*cierre*.00169;
            float d = -v.x-.082;
            float f = d*cos(asentir)+h*sin(asentir);
            v = vec3(-.082-f*cos(girar)+v.z*sin(girar),
                      1.54+h*cos(asentir)-d*sin(asentir),
                      v.z*cos(girar)+f*sin(girar));
        } else if (altura<1.19 && v.x<-.18) {
            // Peso nulo en el codo y progresivo hasta los nudillos.
            // Cambia el apoyo de las manos de a una, a ritmo de la respiración.
            float lado = sign(v.z);
            float dedos = smoothstep(.18,.49,-v.x);
            float gesto = dedos*smoothstep(.28,.97,sin(.92*t+lado*1.5));
            v.z -= lado*gesto*.048;
            v.x += gesto*.037;
            v.y += gesto*(.018+.017*cos(4.14*t));
        }
        VERTEX.x = 1.06+v.x*mix(.80,1.,hombro)/profundidad;
        VERTEX.z = .36725+(v.z+balanceo)/ancho;
        VERTEX.y = v.y+.0056*hombro*aire;
        luz = vec3(1.085,1.06,1.03);
        if(COLOR.a<.94) luz *= 1.-.20*smoothstep(1.415,1.54,altura);
    } else if (COLOR.a > .55) {
        // El medallón permanece circular tanto en el local angosto como en el ancho.
        if(abs(VERTEX.z)<.39 && VERTEX.x<.014 && VERTEX.x>.011) {
            VERTEX.z *= min(1./ancho,1.35);
            VERTEX.y = 2.831+(VERTEX.y-2.831)*min(1.,ancho*1.35);
        }
        chapa = 1.;
        luz = vec3(1.035,1.025,1.0);
    } else if (COLOR.a>.40) {
        luz = vec3(.88,.88,.86);
    } else {
        // La góndola de fondo queda en penumbra y las vitrinas ganan luz bajo el tubo.
        float ao = smoothstep(.38,1.55,fondo);
        float bajo = 1.-smoothstep(.06,.7,altura);
        luz *= 1.03-.24*ao-.18*bajo;
    }
    intensidad = luz*mix(vec3(1.),vec3(1.09,1.04,.97),noche)*(1.-.035*lluvia);
}

void fragment(){
    // El texel blanco identifica las piezas lisas. Evitar derivadas nulas
    // durante el filtrado anisotrópico de tornillos y cantos uniformes.
    vec4 muestra = vec4(1.);
    if(UV.x>.004 || UV.y<.994) muestra = texture(atlas,UV,-.20);
    if (muestra.a<.4) discard;
    vec3 c = muestra.rgb*COLOR.rgb;
    if (chapa>.99) {
        // Variaciones de chapa pintada sobre el rojo del cartel. Dejar intactos
        // los filetes dorados, la medalla y las letras de la marca.
        float rojo = smoothstep(.08,.27,c.r-c.g)*smoothstep(.1,.34,c.r-c.b);
        vec3 variante = sucursal<.5 ? c :
            (sucursal<1.5 ? vec3(.11,.48,.65)*c.r+vec3(c.b*.35) :
            (sucursal<2.5 ? vec3(.1,.52,.42)*c.r+vec3(c.b*.26) :
                           vec3(.62,.18,.46)*c.r+vec3(c.b*.34)));
        c = mix(c,variante,rojo*(1.-smoothstep(.28,.51,c.g)));
    }
    ALBEDO = c*intensidad;
}
