shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 boca = vec4(0.0);
uniform vec3 cabeza = vec3(0.0);

void vertex(){
    if(COLOR.a > 0.5){
        float m = CUSTOM0.x * boca.x;
        float u = VERTEX.z - boca.y * CUSTOM0.y;
        float h = VERTEX.y - 1.54 - m + UV2.x * boca.z - UV2.y * boca.w * 0.00169 - CUSTOM0.w * boca.x * 0.0026;
        float d = -VERTEX.x - 0.082 - m * 0.21 + CUSTOM0.z * boca.y * 0.56;
        vec2 co = cos(cabeza.xy);
        vec2 si = sin(cabeza.xy);
        float f = d * co.x + h * si.x;
        VERTEX = vec3(-0.082 - f * co.y + u * si.y,
                      1.54 + h * co.x - d * si.x + cabeza.z,
                      u * co.y + f * si.y);
    }
}
void fragment(){
    vec4 tinta = texture(atlas, UV);
    if (tinta.a < 0.41) discard;
    ALBEDO = tinta.rgb * COLOR.rgb * 1.11;
}
