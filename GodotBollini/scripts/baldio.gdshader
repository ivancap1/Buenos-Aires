shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float noche = 0.;
uniform float lluvia = 0.;
varying vec3 punto;

void vertex(){
	punto=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// Las raíces se mantienen junto al zócalo.
	if(UV2.y>.9 && UV2.y<1.1){
		VERTEX.xz+=punto.y*vec2(.09,.045)*sin(dot(punto.xz,vec2(.7,.48))+TIME*2.34);
	}
}
void fragment(){
	vec2 uv=UV;
	if(UV2.y>=2.){
		uv=(vec2(456.5,1912.5)+fract(UV2)*vec2(1023.,127.))/vec2(4096.,2048.);
	}
	vec4 muestra=texture(atlas,uv,-.24);
	if(muestra.a<.35)discard;
	float papel=UV2.y<.5 ? UV2.x : 0.;
	float suelo=1.-smoothstep(.0,.69,punto.y);
	float polvo=.5+.5*sin(punto.x*2.85+punto.z*2.33);
	vec3 color=muestra.rgb*COLOR.rgb*(1.-suelo*(.27+.16*polvo));
	vec3 calida=vec3(.35,.232,.124)*(.64+.36*cos(punto.z*.82+punto.x*.71));
	color*=mix(vec3(1.),vec3(.32,.38,.53)+calida*(.64+.4*papel),noche);
	// Con lluvia, el agua oscurece el papel y deja una pátina en los perfiles.
	float rayo=pow(max(0.,1.-abs(VIEW.y)),5.);
	color=mix(color,color*(.83-.15*suelo)+vec3(.078,.087,.106)*rayo*(1.-.79*papel),lluvia);
	ALBEDO=color;
}
