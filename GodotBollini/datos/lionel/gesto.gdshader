shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// Ángulos de inclinación y giro en radianes, avance y respiración.
uniform vec4 postura = vec4(0.855, -0.12, 0.043, 0.0);
uniform vec3 expresion = vec3(0.0);
uniform vec3 escritura = vec3(-0.0151, 0.0004, -0.056);

void vertex() {
    float grupo = UV2.x;
    // Un valor cero conserva la geometría inmóvil de la barra.
    if (grupo >= 0.5) {
        if (grupo < 2.5) {
            const vec3 cuello = vec3(-0.951, 1.451, -5.724);
            const vec2 eje = vec2(0.901747945, 0.432262240);
            vec3 p = VERTEX - cuello;
            if (grupo < 1.5) {
                p.y += dot(expresion.xy, CUSTOM0.xy) - expresion.z * CUSTOM0.z;
                p.x -= expresion.z * CUSTOM0.w;
            }
            float frente = dot(eje, p.xz);
            float lado = dot(vec2(-eje.y,eje.x), p.xz);
            vec2 co = cos(postura.xy);
            vec2 si = sin(postura.xy);
            float f = frente * co.x + p.y * si.x;
            vec2 giro = vec2(eje.x * f - eje.y * lado, eje.y * f + eje.x * lado);
            p.x = co.y * giro.x - si.y * giro.y + postura.z;
            p.y = p.y * co.x - frente * si.x + postura.w;
            p.z = si.y * giro.x + co.y * giro.y;
            VERTEX = p + cuello;
        } else {
            VERTEX += vec3(postura.zw, 0.0) * CUSTOM0.x + escritura * CUSTOM0.y;
        }
    }
}

void fragment() {
    vec4 tinta = texture(atlas, UV);
    if (tinta.a < 0.41) discard;
    ALBEDO = tinta.rgb * COLOR.rgb * 2.0;
}
