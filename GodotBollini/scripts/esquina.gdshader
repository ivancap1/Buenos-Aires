shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float lluvia = 0.;
uniform float noche = 0.;
varying vec3 punto;
varying vec2 fachada;
varying vec2 variacion;
varying float luz;
varying vec2 muestra;

void vertex() {
	// El nombre propio se reserva para la ochava más próxima al pasaje.
	muestra = UV;
	vec2 leyenda=(UV*2048.-vec2(621.,1593.))/vec2(589.,72.);
	if (all(greaterThanEqual(leyenda,vec2(0.))) && all(lessThanEqual(leyenda,vec2(1.)))
			&& distance(MODEL_MATRIX[3].xz,vec2(12.5,-4.3))>190.) {
		// Frisos de piedra y molduras del mismo atlas en las otras torres.
		muestra=(vec2(11.,378.)+leyenda*vec2(790.,31.))/2048.;
	}
	punto = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	fachada = vec2(VERTEX.x - VERTEX.z, VERTEX.y);
	float fase = dot(MODEL_MATRIX[3].xz,vec2(.871,.423));
	variacion = fract(vec2(fase,fase*2.258));
	luz = step(.52,fract(fase + UV2.y*.384));
}
vec3 suciedad(vec2 p) {
	return textureLod(atlas,(vec2(64.5,1530.5)+fract(p)*511.)/2048.,0.).rgb;
}
void fragment(){
	vec4 t = texture(atlas,muestra,-.25);
	if (t.a<.37) discard;
	vec3 base=t.rgb*COLOR.rgb;
	float modo=floor(UV2.x+.5);
	float foco=0.;
	if(modo<.5 || modo==3.){
		float zocalo=1.-smoothstep(.36,2.15,punto.y);
		vec2 plano=fachada+variacion*17.;
		float horizontal = step(.86,abs(normalize(cross(dFdx(punto),dFdy(punto))).y));
		plano=mix(plano,punto.xz,horizontal);
		vec3 revoque=suciedad(plano*.092);
		vec3 goteras=suciedad(plano*vec2(.215,.063));
		float manchas=smoothstep(.40,.75,revoque.r*.68+goteras.g*.32+.1*zocalo);
		float surco=smoothstep(.52,.79,goteras.r*.58+goteras.g*.42);
		float detalle=1.-smoothstep(.009,.08,length(fwidth(punto)));
		base*=vec3(.974,.963,.921)+vec3((revoque.b-.5)*.099*detalle);
		base*=mix(vec3(.957,.979,1.018),vec3(1.025,.975,.946),variacion.x);
		base*=1.-.12*zocalo-.16*manchas-.068*surco-.043*lluvia;
		base=mix(base,base*vec3(.48,.529,.365),zocalo*manchas*.52);
		if(modo==3.) foco=.52*luz*smoothstep(.05,.41,base.r)*smoothstep(.0,.17,base.r-base.b);
	} else if(modo==1.){
		foco=.91*smoothstep(.05,.56,base.r);
	} else if(modo==4.){
		foco=luz*smoothstep(.03,.335,base.r);
		base*=1.-lluvia*.09;
	} else if(modo==5.) {
		foco=.9;
	}
	vec3 sombra=base*vec3(.267,.347,.471)+base*vec3(.956,.668,.31)*foco;
	sombra+=vec3(.182,.092,.035)*foco;
	ALBEDO=mix(base,sombra,noche);
}
