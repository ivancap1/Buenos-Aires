shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

uniform float intensidad = 0.31;
void fragment(){
	vec2 d = UV*2.0-1.0;
	float radio = length(d);
	float borde = sin(d.x*17.0+d.y*11.0)*cos(d.y*24.0-d.x*5.0);
	float oclusion = 1.0-smoothstep(0.04,0.34,radio);
	float copa = 1.0-smoothstep(0.28,0.91,radio+borde*0.09);
	ALBEDO = vec3(0.045,0.052,0.047);
	ALPHA = intensidad*(copa*(0.72+borde*0.23)+oclusion*0.5);
}
