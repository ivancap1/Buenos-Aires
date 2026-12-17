shader_type spatial;
render_mode unshaded, cull_disabled;

float pulso_farol(vec2 xz) {
    float s = dot(xz,vec2(0.792,1.463));
    float t = TIME + 5.0*sin(s);
    return 1.0-0.9*smoothstep(1.31,1.79,sin(t*2.28)+sin(t*0.94))*smoothstep(-0.48,0.15,sin(t*31.9)+0.42*cos(t*61.3));
}
uniform sampler2D planta : filter_linear, repeat_disable;
uniform sampler2D reflejos : filter_nearest, repeat_disable;
uniform sampler2D base : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D piedra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D baldosa : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D calle : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pasto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sendero : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float noche = 0.;
uniform float lluvia = 0.;
varying vec3 mundo;
varying vec2 faroles;
void vertex(){
	mundo = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	faroles = vec2(pulso_farol(vec2(13.23744,-7.87053)),pulso_farol(vec2(5.23982,-7.1202)));
}

void fragment(){
	vec2 p = mundo.xz;
	vec2 uv_mapa = p / 144. + .5;
	vec3 vista = CAMERA_POSITION_WORLD - mundo;
	float distancia = length(vista);
	vec3 fondo = texture(base,uv_mapa).rgb;
	vec2 luz = texture(planta,uv_mapa).ba;
	vec2 datos = texelFetch(planta,clamp(ivec2(uv_mapa*576.),ivec2(0),ivec2(575)),0).rg;
	int tipo = int(datos.r*255.+.5);
	vec2 d = p - vec2(12.5,-4.3);
	mat2 giro = mat2(vec2(.77006519,-.63796521),vec2(.63796521,.77006519));
	vec2 st = giro*d+vec2(4.55,-3.38);
	// El cordón sigue el eje de la cortada, con los dos desvíos en las ochavas.
	if((tipo==2 || tipo==8) && st.y> -30.93 && st.y<62.7 && abs(st.x)<4.10){
		float eje = 1.05*clamp(max((-st.y-24.9)/6.03,(st.y-59.)/3.7),0.,1.);
		tipo = abs(st.x-eje)<2.65 ? 8 : 2;
	}
	vec2 gx = dFdx(p);
	vec2 gy = dFdy(p);
	vec2 trama = (p + vec2(2451.,1867.))/6.4;
	vec3 tono = fondo;
	float agua = lluvia;
	vec2 relieve = vec2(0.);
	float oclusion = clamp(luz.x*1.4166667,0.32,1.30);
	float cerca = 1.-smoothstep(14.,39.,distancia);
	if (cerca>0.) {
		if (tipo==8) {
			vec2 t = st+vec2(.107*sin(.94*st.y)+.057*sin(.38*st.y),
				.025*sin(.97*st.x+.21*st.y)+.014*sin(2.3*st.x-.83*st.y));
			t /= 4.6;
			vec2 tx = giro*gx/4.6;
			vec2 ty = giro*gy/4.6;
			float g = textureGrad(piedra,t,tx,ty).r;
			float gx1 = textureGrad(piedra,t+vec2(.0017,0.),tx,ty).r;
			float gy1 = textureGrad(piedra,t+vec2(0.,.0017),tx,ty).r;
			relieve = transpose(giro)*clamp(vec2(gx1,gy1)-g,vec2(-.2),vec2(.2));
			float borde = smoothstep(1.96,2.75,abs(st.x));
			agua = clamp(lluvia+.30*borde+smoothstep(.59,.94,.43+.28*sin(dot(st,vec2(3.24,1.51)))+
				.23*sin(dot(st,vec2(-1.82,2.16)))+.13*sin(dot(st,vec2(9.37,5.65)))-.42*g)*.53,0.,1.);
			vec3 granito = mix(vec3(.73,.75,.81),vec3(.58,.54,.42),borde);
			tono = granito * max(.015,g+dot(relieve,vec2(-.31,.35))) * (.25+.75*oclusion);
		} else if(tipo==2) {
			float ang = datos.g*1.57079633;
			vec2 a = vec2(cos(ang),sin(ang));
			mat2 rot = mat2(vec2(a.x,-a.y),a.yx);
			tono = textureGrad(baldosa,rot*d/6.4,rot*gx/6.4,rot*gy/6.4).rgb * oclusion;
		} else if(tipo==3 || tipo==12) {
			tono = textureGrad(pasto,trama,gx/6.4,gy/6.4).rgb * oclusion * .92;
		} else if(tipo==9 || tipo==10 || tipo==13) {
			tono = textureGrad(sendero,trama,gx/6.4,gy/6.4).rgb * oclusion * (tipo==9?.63:.91);
		} else if(tipo==0 || tipo==1) {
			tono = textureGrad(calle,trama,gx/6.4,gy/6.4).rgb * oclusion;
		}
		tono = mix(fondo,tono,cerca*.96);
	}
	vec2 a = p-vec2(13.23744,-7.87053);
	vec2 b = p-vec2(5.23982,-7.1202);
	float fallos = dot(max(vec2(0.),1.-vec2(dot(a,a),dot(b,b))*.022),faroles);
	vec3 foco = vec3(1.,.632,.268) * (.51*luz.y+.31*fallos);
	vec3 nocturno = tono*(vec3(.31,.39,.55)+foco*1.75)+foco*.25;
	vec3 c = mix(tono,nocturno,noche);
	if (agua>.001 && cerca>0. && (tipo==8 || tipo==2 || tipo==0 || tipo==1)) {
		vec3 n = normalize(vec3(relieve.x*.33,1.,relieve.y*.33));
		vec3 r = reflect(-normalize(vista),n);
		vec4 dato = texture(reflejos,uv_mapa);
		vec2 delta = (dato.rg*255.-128.)*.1 + .25 - fract(p*2.)*.5;
		vec3 lampara = normalize(vec3(delta.x,dato.b*9.107,delta.y));
		float especular = pow(clamp(dot(r,lampara),0.,1.),42.) * dato.a;
		float cielo = pow(clamp(1.-abs(r.y),0.,1.),3.);
		vec3 reflejo = mix(vec3(.22,.26,.34),vec3(.04,.07,.14),noche)*cielo;
		reflejo += vec3(.77,.43,.15)*especular*noche*clamp(.3+2.*luz.y+.7*fallos,0.,1.);
		c += agua*cerca*(reflejo-.23*c);
	}
	ALBEDO = max(c,vec3(.008));
}
