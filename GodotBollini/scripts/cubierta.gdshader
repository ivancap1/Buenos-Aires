shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D revoque : filter_linear_mipmap,repeat_enable;
uniform float noche = 0.;
uniform float lluvia = 0.;
varying vec3 pared;
void vertex(){
	pared=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 moteado=texture(revoque,pared.xz/8.).rgb;
	vec3 s=mix(vec3(.45,.421,.386),vec3(.46,.316,.23),fract(pared.y*.841));
	s*=.75+.27*moteado.r+.18*moteado.b;
	ALBEDO=s*mix(vec3(1.),vec3(.23,.31,.48),noche)*(1.-.17*lluvia);
}
