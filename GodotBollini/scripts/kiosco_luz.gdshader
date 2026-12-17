shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;
uniform float noche = 0.;
uniform float lluvia = 0.;
varying vec2 calle;
varying float brillo;

void vertex(){
    calle = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
    brillo=noche*(1.-smoothstep(31.,59.,length(MODELVIEW_MATRIX[3].xyz)));
}
void fragment(){
    vec2 rel = vec2((UV.x-.5)*1.8,UV.y);
    float sombra = max(0.,1.-dot(rel,rel));
    float gotas = sin(dot(calle,vec2(14.6,11.3)))*cos(dot(calle,vec2(-23.8,16.2)));
    ALBEDO = vec3(.96,.79,.53);
    float potencia = brillo*sombra*sombra*(.18+lluvia*(.038+.043*gotas));
    float trama = fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))))-.5;
    ALPHA = max(0.,potencia+trama*min(.005,potencia));
}
