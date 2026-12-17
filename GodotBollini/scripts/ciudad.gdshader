shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D cordones : filter_linear, repeat_disable;
uniform sampler2D casas : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D altos : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D pisos : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D locales : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D murales : source_color,filter_linear_mipmap;
uniform sampler2D revoque : filter_linear_mipmap, repeat_enable;
uniform float lluvia = 0.;
uniform float noche = 0.0;

varying vec3 mundo;
void vertex(){
	mundo = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	float tipo = floor(UV2.x+0.5);
	float brillo = abs(UV2.y);
	vec2 baldosa = vec2(fract(UV.x), 1.0-UV.y);
	vec3 c = vec3(0.34,0.30,0.26);
	float l = 0.0;
	if(tipo<=12.0){
		float a = max(0.0,UV.y-1.0);
		float temp = mod(tipo, 3.0);
		if(UV.y<1.0){
			float frente = (UV2.x-tipo)*16.;
			if(frente>1.0) baldosa.y = 1.-mundo.y/frente;
			vec2 uv = clamp(baldosa,vec2(0.002),vec2(0.998));
			if(UV2.y<0.){
				// El paño sobre el cartel es un dintel, jamás una fracción de vidriera.
				c = vec3(.645,.61,.545)*(.89+.09*smoothstep(3.22,3.33,mundo.y));
				c *= 1.-.24*(1.-smoothstep(.009,.02,abs(mundo.y-3.35)));
			}else if(tipo < 5.5){
				uv.x = (uv.x+mod(tipo,4.0))*0.25;
				c = texture(locales,uv).rgb;
				l = 0.51;
			}else{
				uv.x = (uv.x+temp)/3.0;
				c = texture(casas,uv).rgb;
			}
		}else{
			vec2 uv = vec2(fract(UV.x),1.0-fract(a));
			if(temp<1.0){
				c = texture(altos,uv*vec2(0.551,0.461)+vec2(0.002,0.006)).rgb;
			}else if(temp<2.0){
				c = texture(altos,uv*vec2(0.440,0.493)+vec2(0.559,0.004)).rgb;
			}else{
				uv = (uv + vec2(mod(tipo,2.0),mod(floor(a),2.0))) * 0.5;
				c = texture(pisos,uv).rgb;
			}
			c *= mix(0.71,1.0,smoothstep(0.0,0.047,fract(a)));
			c *= mix(vec3(0.94,0.98,1.07),vec3(1.09,1.0,0.91),mod(tipo,5.0)/4.0);
		}
		float d = max(0.0,c.r-c.b);
		l += smoothstep(0.12,0.44,d)*smoothstep(0.45,0.92,c.r);
		c *= mix(0.63,1.19,smoothstep(0.0,0.57,mundo.y));
	}else if(tipo==13.0){
		// Medianera ciega con juntas de revoque, sin vidrieras repetidas.
		c=mix(vec3(.53,.49,.43),vec3(.70,.68,.615),brillo);
		float hilada=fract(mundo.y/3.34);
		c*=.86+.13*smoothstep(0.,.06,hilada);
		l=0.;
	}else if(tipo==40.0){
		// Cortar cada franja al llegar a la cuneta, también en diagonales.
		float borde=texture(cordones,(mundo.xz+vec2(1664.5))/3328.0).r;
		if(baldosa.x>0.46 || borde*255.0>=126.5) discard;
		c=vec3(0.88,0.85,0.76)*(0.95+0.05*sin(dot(mundo.xz,vec2(12.5,16.1))));
	}else if(tipo==35.0 || tipo==36.0){
		c=texture(murales,vec2(0.002+baldosa.x*0.496+(tipo-35.0)*0.5,baldosa.y)).rgb;
	}
	if(tipo<=13.0){
		// La gravedad fija la dirección del agua. La humedad del zócalo
		// depende de la posición real, sin reiniciarse al cambiar de paño.
		float u=dot(mundo.xz,vec2(.701,.737));
		vec3 costra=texture(revoque,vec2(u+.23*mundo.z,mundo.y)*vec2(.155,.118)).rgb;
		vec3 veta=texture(revoque,vec2(dot(mundo.xz,vec2(-.81,.57)),mundo.y)*vec2(.119,.078)).rgb;
		float grano=costra.b-.5;
		float gotera=smoothstep(.49,.83,.52*costra.g+.35*veta.g+.13*costra.r);
		float humedad=1.-smoothstep(.04,1.13+1.18*costra.r,mundo.y);
		float moho=smoothstep(.42,.75,mix(costra.r,veta.r,.41)+.20*humedad);
		float roto=smoothstep(.68,.79,costra.b*.38+costra.r*.40+veta.g*.22);
		float luz=smoothstep(.10,.38,dot(c,vec3(.30,.58,.12)));
		float desgaste=(.44+.56*luz)*(tipo==13.0?1.:.86);
		c*=1.+desgaste*(.104*grano-.18*gotera-.13*moho-.15*humedad-.06*lluvia);
		c=mix(c,c*vec3(.60,.68,.49),humedad*moho*.84);
		c=mix(c,vec3(.38,.307,.237)*(.67+.39*veta.b),roto*moho*.38*desgaste);
		c+=vec3(.088,.081,.068)*humedad*smoothstep(.56,.77,.68*veta.r+.32*grano+.15);
	}
	c *= brillo;
	ALBEDO = mix(c, c*(vec3(0.25,0.31,0.44)+min(l,1.0)*vec3(0.91,0.78,0.57)), noche);
}
