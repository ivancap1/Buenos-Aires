shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D plano : filter_linear, repeat_disable;
uniform sampler2D cordones : filter_linear, repeat_disable;
uniform sampler2D asfalto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D baldosa : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sendero : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D pasto : source_color, filter_linear_mipmap, repeat_enable;
uniform float noche = 0.0;
uniform float lluvia = 0.0;
varying vec2 pos;

void vertex(){
	pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

void fragment(){
	vec2 celda = pos + vec2(1664.5);
	vec2 uv = celda/3328.0;
	float tipo = texture(plano,uv).r*3.1875;
	float d = (texture(cordones,uv).r*255.0-128.0)*0.04;
	// La distancia al borde sí se interpola. La orientación, en cambio,
	// cambia de golpe en una esquina. Derivar sólo las coordenadas locales.
	float a = texelFetch(cordones,clamp(ivec2(celda),ivec2(0),ivec2(3327)),0).g*1.570796327;
	vec2 eje = vec2(cos(a),sin(a));
	mat2 giro = mat2(vec2(eje.x,-eje.y),eje.yx);
	vec2 local = giro*pos;
	vec2 p = pos/6.4;
	vec2 dx = giro*dFdx(p);
	vec2 dy = giro*dFdy(p);
	float aa = clamp(fwidth(d)*0.62,0.005,0.9);
	vec3 brea = texture(asfalto,p).rgb;
	vec3 losa = textureGrad(baldosa,local/6.4,dx,dy).rgb;
	vec3 tierra = texture(sendero,p*1.83).rgb;
	float desgaste = dot(tierra,vec3(0.35,0.53,0.12));
	float pano_luz = 0.047*sin(dot(pos,vec2(0.63,-0.37)))+0.041*sin(dot(pos,vec2(0.23,0.37)));
	float mugre = (1.0-smoothstep(0.04,0.6,abs(d)))*clamp(0.99-1.43*desgaste+pano_luz,0.0,1.0);
	vec3 piso = mix(brea*1.09,losa*1.055,smoothstep(-aa,aa,d));
	// Cordón de piezas de granito. Las juntas y el labio de la cuneta
	// se atenúan antes de medir menos de un píxel.
	float borde = smoothstep(-aa,aa,d)*(1.0-smoothstep(0.18-aa,0.18+aa,d));
	float canto = abs(fract(local.x*0.965+0.5)-0.5);
	float junta = (1.0-smoothstep(0.003,0.014+aa,canto))*(1.0-smoothstep(0.015,0.08,aa));
	vec3 granito = vec3(0.215,0.209,0.2)+tierra*0.62+vec3(brea.g*0.17-junta*0.16);
	float sombra = 1.0-smoothstep(0.01,0.056+aa,abs(d+0.024));
	piso = mix(piso,granito,borde);
	piso = mix(piso,tierra*vec3(0.72,0.78,0.54),mugre);
	piso *= (1.0+pano_luz)*(1.0-0.48*sombra*(1.0-smoothstep(0.04,0.22,aa)));
	if(tipo>1.42 && d>1.0){
		vec3 cesped = texture(pasto,p).rgb;
		piso = mix(piso,cesped,smoothstep(1.42,1.98,tipo));
		piso = mix(piso,vec3(0.20,0.35,0.41),smoothstep(2.3,2.87,tipo));
	}
	// Agua acumulada a lo largo de la cuneta y sobre parches del asfalto.
	float cuneta = 1.0-smoothstep(0.09,0.39,abs(d+0.19));
	float agua = (1.0-smoothstep(-0.09,0.08,d))*smoothstep(0.33,0.51,desgaste+0.2*cuneta+pano_luz);
	float reflejo = pow(max(0.0,1.0-abs(normalize(CAMERA_POSITION_WORLD-vec3(pos.x,0.0,pos.y)).y)),3.0);
	piso = mix(piso,piso*0.74+vec3(0.24,0.29,0.34)*(0.13+agua)*reflejo,lluvia);
	ALBEDO = piso*mix(vec3(1.0),vec3(0.31,0.38,0.50),noche);
}
