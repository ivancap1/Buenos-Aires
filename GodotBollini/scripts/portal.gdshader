shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float noche = 0.0;
uniform float lluvia = 0.0;
varying vec2 muestra;
varying vec2 pared;
varying float encendida;
varying float altura;

float mancha(vec2 p){
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	float s = dot(i,vec2(1.,49.));
	vec4 h = fract(sin(s+vec4(0.,1.,49.,50.))*1271.36);
	return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}

void vertex(){
	vec2 centro = MODEL_MATRIX[3].xz;
	pared = vec2(VERTEX.x+dot(centro,vec2(.263,.627)),VERTEX.y);
	encendida = step(.37,fract(dot(centro,vec2(.147,.139))));
	altura = VERTEX.y;
	muestra = UV;
	if (UV2.x>.5){
		// Las cuatro cifras usan porcelana de una única textura, sin un nodo por número.
		float cifra = UV2.x<1.5 ? INSTANCE_CUSTOM.r : UV2.x<2.5 ? INSTANCE_CUSTOM.g : UV2.x<3.5 ? INSTANCE_CUSTOM.b : INSTANCE_CUSTOM.a;
		float n = floor(cifra*10.+.5);
		muestra.x += n*47.9/2048.;
		if(n>9.5) muestra=vec2(12.,1763.)/2048.;
	}
}

void fragment(){
	// Los perfiles y molduras llevan color de vértice. Una UV fija en su
	// recuadro blanco puede dar muestras negras en el filtro anisotrópico.
	vec3 color = COLOR.rgb;
	if (muestra.x<.85 || muestra.y<.91) color*=texture(atlas,muestra).rgb;
	// Salitre, verdín de zócalo y marcas verticales de escurrimiento.
	if(altura<1.05){
		float base = mancha(pared*vec2(2.9,1.6));
		float h = mancha(pared*vec2(19.6,18.7));
		float limite = .165+.49*base+.16*h+.13*lluvia;
		float humedad = 1.-smoothstep(limite-.24,limite,altura);
		color *= 1.-humedad*(.19+.26*h+.08*lluvia);
		color = mix(color,vec3(.133,.145,.083),humedad*smoothstep(.38,.89,h)*.5);
	}
	float reguero=mancha(pared*vec2(9.4,.69));
	color *= 1.-(.06+.12*lluvia)*smoothstep(.46,.93,reguero)*smoothstep(1.3,3.74,altura);
	float vidrio = UV2.y;
	float brillo = smoothstep(.03,.51,max(color.r,color.g));
	vec3 iluminado = color*vec3(.36,.402,.53);
	iluminado += vec3(1.,.64,.29)*vidrio*(.15+.85*brillo)*(.54+.46*encendida);
	if(vidrio>1.) iluminado+=vec3(.52,.315,.112);
	if(UV2.x>.5) iluminado+=color*.34;
	ALBEDO = mix(color,iluminado,noche);
}
