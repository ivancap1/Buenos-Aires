shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float noche = 0.0;
uniform float lluvia = 0.0;
varying vec3 mundo;
varying vec3 local;
varying float destello;

void vertex(){
	local=VERTEX;
	mundo=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// Las balizas naranjas de cabina y barreras no comparten el mismo pulso.
	float reloj=fract(TIME*1.26+step(5.,local.x)*.39+step(5.,-local.x)*.78);
	destello=1.-smoothstep(.02,.18,abs(reloj-.5));
}

void fragment(){
	// Las piezas metálicas lisas tienen UV constante. No muestrear una huella
	// anisotrópica de área nula sobre esas caras.
	float material=floor(UV2.x+.5);
	vec4 muestra=material==6.?vec4(1.):texture(atlas,UV,-.27);
	if(muestra.a<.43) discard;
	vec3 c=muestra.rgb*COLOR.rgb;
	float desgaste=1.-smoothstep(.0,.48,local.y);
	vec3 sol=mix(vec3(.995,.996,1.),vec3(.385,.428,.546),noche);
	float grano=fract(52.982*fract(dot(floor(local*180.),vec3(.06711,.00584,.103))));
	if (material==2.){
		// Los brillos del vidrio se desplazan con el observador.
		vec3 ojo=normalize(CAMERA_POSITION_WORLD-mundo);
		vec3 normal=normalize(cross(dFdx(mundo),dFdy(mundo)));
		vec3 r=reflect(-ojo,normal);
		float borde=pow(clamp(1.-abs(dot(ojo,normal)),0.,1.),2.7);
		float raya=smoothstep(.927,1.,sin(dot(r,vec3(8.,3.6,11.))));
		c+=vec3(.65,.79,.90)*(.21*borde+.087*raya);
		c=mix(c,c*.86+vec3(.04,.06,.096),lluvia);
	} else if(material==4.){
		// Las bandas y placas tienen pintura retrorreflectante.
		sol=mix(sol,vec3(.94,.82,.65),.59*noche);
	} else if(material==5.){
		c*=.75;
	} else if(material==3.){
		sol=vec3(1.);
		c=c*.85+vec3(.82,.49,.091)*destello;
	} else {
		float fino=1.-smoothstep(.005,.027,length(fwidth(mundo)));
		c*=1.+(grano-.5)*.14*fino;
		c=mix(c,vec3(.32,.232,.161),desgaste*(.22+.21*grano*fino));
		if(material==1. || material==6.){
			vec3 n=normalize(cross(dFdx(mundo),dFdy(mundo)));
			vec3 ojo=normalize(CAMERA_POSITION_WORLD-mundo);
			float satinado=pow(max(0.,dot(reflect(-ojo,n),normalize(vec3(.4,1.,-.44)))),16.);
			c+=vec3(.88,.91,1.)*satinado*(.078+.24*lluvia)*UV2.y;
		}
		c*=1.-.097*lluvia;
	}
	// La baliza derrama luz en el borde del techo y en la placa metálica.
	vec3 foco=abs(local.x)>9.?vec3(sign(local.x)*10.625,2.43,.572):vec3(-1.023,3.185,-.435);
	float reflejo=1.-smoothstep(.08,.72,length(local-foco));
	ALBEDO=c*sol+vec3(.45,.19,.022)*reflejo*reflejo*destello*(.34+.66*noche);
}
