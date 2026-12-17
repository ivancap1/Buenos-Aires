shader_type spatial;
render_mode unshaded,cull_disabled;

uniform sampler2D piezas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D baldosa : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float noche = 0.0;
uniform float lluvia = 0.0;
varying vec3 lugar;
varying vec2 mosaico;

void vertex(){
	lugar = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	mosaico = vec2(dot(MODEL_MATRIX[0].xz,lugar.xz),dot(MODEL_MATRIX[2].xz,lugar.xz))/6.4;
}

void fragment(){
	vec3 base = texture(piezas,UV).rgb;
	vec3 losa = texture(baldosa,mosaico).rgb;
	if(UV2.x>0.5){
		base = UV2.x>1.5 ? COLOR.rgb : losa*1.055;
	}
	// Pequeño contraste en las caras de las placas que se despegaron.
	vec3 normal = normalize(cross(dFdx(lugar),dFdy(lugar)));
	if(normal.y<0.0){normal = -normal;}
	float luz = 0.74+0.26*normal.y+dot(normal.xz,vec2(0.13,0.14));
	float tono = 0.047*sin(dot(lugar.xz,vec2(0.63,-0.37)))+0.041*sin(dot(lugar.xz,vec2(0.23,0.37)));
	base *= luz*(1.0+tono);
	float reflejo = pow(max(0.0,1.0-abs(normalize(CAMERA_POSITION_WORLD-lugar).y)),3.0);
	base = mix(base,base*0.74+vec3(0.24,0.29,0.34)*UV2.y*reflejo,lluvia);
	ALBEDO = base*mix(vec3(1.0),vec3(0.31,0.38,0.50),noche);
}
