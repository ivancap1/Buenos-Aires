shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D revoque : filter_linear_mipmap,repeat_enable;
varying vec3 pared;
uniform bool salon = false;
uniform bool piso = false;
uniform float noche : hint_range(0, 1) = 0.0;

float pulso_farol(vec2 xz) {
    float s = dot(xz,vec2(0.792,1.463));
    float t = TIME + 5.0*sin(s);
    return 1.0-0.9*smoothstep(1.31,1.79,sin(t*2.28)+sin(t*0.94))*smoothstep(-0.48,0.15,sin(t*31.9)+0.42*cos(t*61.3));
}
varying float encendido;
void vertex(){
	pared=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	encendido = 1.0;
	if (!salon && !piso && noche > 0.01) {
		vec3 v = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
		vec3 a = vec3(13.23744,3.78231,-7.87053);
		vec3 b = vec3(5.23982,3.84443,-7.12020);
		if(distance(a,v)<0.365) encendido = pulso_farol(a.xz);
		if(distance(b,v)<0.365) encendido = pulso_farol(b.xz);
	}
}
void fragment(){
    vec4 tinta = texture(atlas, UV, -0.25);
    if(tinta.a < 0.41) discard;
    vec3 c = tinta.rgb;
    if (!piso) c *= COLOR.rgb * 2.0;
    if(!salon){
        if(!piso && pared.y>.24 && pared.y<34.){
            vec3 veta = texture(revoque,vec2(dot(pared.xz,vec2(.73,-.81)),pared.y)*.132).rgb;
            float cal = smoothstep(.27,.61,dot(c,vec3(.29,.61,.1)))*(1.-smoothstep(.12,.3,c.r-c.b));
            float musgo = 1.-smoothstep(.3,1.85,pared.y);
            float agua = smoothstep(.46,.82,.61*veta.g+.39*veta.r);
            c*=1.+cal*(.09*(veta.b-.5)-.13*agua-.22*musgo*veta.r);
        }
        float farol = piso ? 0.0 : UV2.y;
        float foco = piso ? 0.0 : UV2.x;
        float calido = smoothstep(0.58,0.90,c.r)*smoothstep(0.09,0.34,c.r-c.b);
        vec3 luz = vec3(1.0,0.64,0.255) * (farol*(0.32+c.r*0.6) + calido*0.75);
        vec3 nocturna = c * vec3(0.285,0.355,0.51) + (luz + c*foco*1.17)*encendido;
        c = mix(c, nocturna, noche);
    }
    ALBEDO = c;
}
