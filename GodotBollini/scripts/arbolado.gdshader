shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float noche = 0.0;
uniform float lluvia = 0.0;
varying float luz;

void vertex(){
	vec3 mundo = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	// Solo se mecen los extremos de la copa y las puntas de los brotes.
	float copa = mod(UV2.y,2.0);
	float punta = UV2.x * max(copa,smoothstep(0.025,0.18,VERTEX.y)*0.10);
	float viento = sin(TIME*1.43 + dot(mundo.xz,vec2(0.41,0.29))) + 0.36*cos(TIME*2.18+mundo.y);
	VERTEX.xz += vec2(0.036,0.025)*viento*punta*(1.0+lluvia*0.7);
	luz = 0.98 + copa*(0.10 + 0.26*smoothstep(3.5,9.0,mundo.y));
	luz *= 1.0+0.065*cos(dot(MODEL_MATRIX[3].xz,vec2(5.4,1.7)));
	// Las hojas pequeñas y los racimos interiores ya no cubren píxeles a
	// distancia. El lote de brotes del pasaje tiene su origen en (0,0).
	vec2 tronco = MODEL_MATRIX[3].xz;
	if(UV2.y > 1.5 && length(tronco) > 0.01 &&
			distance(CAMERA_POSITION_WORLD.xz,tronco) > 31.0+copa*25.0){
		VERTEX = vec3(0.0);
	}
}

void fragment(){
	vec4 texel = texture(atlas,UV);
	if(texel.a < 0.39) discard;
	vec3 tono = texel.rgb*luz*mix(vec3(1.0),vec3(0.29,0.37,0.51),noche);
	ALBEDO = tono*(1.0-lluvia*0.13);
}
