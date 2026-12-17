shader_type spatial;
render_mode unshaded,cull_disabled;

uniform sampler2D atlas: source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D revoque: filter_linear_mipmap,repeat_enable;
uniform float noche = 0.0;
uniform float lluvia = 0.0;
varying float encendida;
varying vec2 veta;
varying vec2 relleno;

void vertex() {
	// UV2.x = distancia normalizada desde la pinza o el borde de la maceta.
	// La fase depende de la posición real de la prenda, no del número de instancia.
	vec3 mundo = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	relleno = vec2(dot(mundo.xz,vec2(.74,-.842)),mundo.y);
	veta = VERTEX.xy + VERTEX.z*vec2(.615,-.732);
	float caida = UV2.x;
	if (caida > 0.0) {
		float fase = 1.56*TIME + dot(mundo, vec3(1.72, 0.56, 1.34));
		float brisa = sin(fase) + 0.38*sin(1.64*fase+4.5*caida);
		float vuelo = caida*caida*(0.038+lluvia*0.021);
		VERTEX.z += brisa*vuelo;
		VERTEX.y += vuelo*(0.21*brisa*brisa);
		VERTEX.x += vuelo*0.42*cos(fase+0.5);
	}
	encendida = step(0.49,fract(dot(MODEL_MATRIX[3].xyz,vec3(.143,.137,.237))));
}
void fragment() {
	vec4 t = texture(atlas,UV);
	if(t.a < .35)discard;
	vec3 base = t.rgb*COLOR.rgb;
	// En las carpinterías sólo se encienden los paños interiores.
	float vidrio = 0.0;
	if(UV2.y>.99){
		vec2 xy=vec2(fract((2048.0*UV.x-8.)/418.),(2048.0*UV.y-1576.)/383.);
		vec2 m=smoothstep(vec2(.335,.289),vec2(.350,.310),xy)
			*(1.-smoothstep(vec2(.645,.88),vec2(.66,.905),xy));
		vidrio = m.x*m.y*encendida*smoothstep(.036,.235,base.r);
	}
	if (UV2.y>.4 && UV2.y<.6) {
		// Los cantos y las ménsulas recuperan el grano de la piedra del marco.
		vec2 recorte = vec2(10.0,1578.0)+fract(veta*.82)*vec2(46.0,299.0);
		vec3 piedra = texture(atlas,recorte/2048.0).rgb;
		base *= mix(vec3(1.0),piedra*2.56,0.40);
	}
	if(UV2.y>.4){
		vec3 marcas=texture(revoque,relleno*vec2(.16,.13)).rgb;
		base*=.97+.101*(marcas.b-.5)-.21*smoothstep(.45,.78,.68*marcas.g+.32*marcas.r);
	}
	vec3 sombra = base*vec3(.268,.347,.465)+vidrio*vec3(.78,.46,.17);
	ALBEDO = mix(base,sombra,noche)*(1.-.10*lluvia);
}
