shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;

// La misma proyección angular de Bollini. R y G describen las nubes, B las estrellas.
uniform sampler2D nubes : filter_linear, repeat_enable;
uniform sampler2D ocaso : source_color, filter_linear, repeat_disable;
uniform vec3 sol = vec3(0.2, 0.8, -0.56);
uniform vec3 mezcla = vec3(1.0, 0.0, 0.0);
uniform float agua = 0.0;
varying vec3 esfera;

void vertex() {
	esfera = VERTEX;
}

void fragment() {
	vec3 rumbo = normalize(esfera);
	float angulo = atan(rumbo.x, -rumbo.z);
	float y = clamp(rumbo.y, 0.0, 1.0);
	float s = sqrt(y);
	float franja = 1.0 - abs(mod(angulo / PI + 0.52, 2.0) - 1.0);
	vec2 uv = vec2(angulo / TAU + 0.5, clamp(1.0 - asin(y) * (2.0 / PI), 0.0007, 0.9993));
	vec3 info = texture(nubes, uv).rgb;
	float dia = mezcla.r;
	float noche = mezcla.g;
	float tarde = mezcla.b;
	float nube = info.r;
	float g = info.g;
	vec3 color_dia = mix(vec3(0.752,0.87,0.956), vec3(0.091,0.315,0.632), s);
	vec3 color_noche = mix(vec3(0.012,0.026,0.08), vec3(0.201,0.18,0.29), (1.0-s)*(1.0-s));
	vec3 color_tarde = texture(ocaso, vec2(franja, clamp(0.986-1.29*y, 0.001, 0.998))).rgb;
	vec3 c = color_dia * dia + color_noche * noche + color_tarde * tarde;
	vec3 bruma = mix(vec3(0.4,0.49,0.63), vec3(1.03,1.025,1.0),g)*dia;
	bruma += mix(vec3(0.32,0.24,0.37),vec3(1.02,0.70,0.56),g)*tarde;
	bruma += mix(vec3(0.052,0.071,0.14),vec3(0.162,0.186,0.26),g)*noche;
	c = mix(c, bruma, nube*(1.0-0.44*tarde));
	c += info.b*vec3(0.96,0.982,1.14)*noche*(1.0-0.93*nube)*smoothstep(0.05,0.28,y)*1.32;
	float arco = clamp(dot(rumbo, sol), -1.0, 1.0);
	if (arco > 0.65 && sol.y > 0.0) {
		float d = 1.0-arco;
		float halo = smoothstep(0.65,0.93,arco)*(0.34/(1.0+d*27.0)+0.67/(1.0+d*1820.0));
		float disco = 1.0-smoothstep(0.000038,0.000078,d);
		float brillo = (1.0-0.87*nube)*smoothstep(0.0,0.045,sol.y);
		c += vec3(1.0,0.72+0.17*dia,0.43+0.24*dia)*brillo*(halo+disco*1.45);
		c += vec3(1.0,0.87,0.67)*nube*(1.0-nube)*0.65/(1.0+d*52.0);
	} else if (arco < -0.84 && noche > 0.01) {
		float d = 1.0+arco;
		float luna = 0.18/(1.0+d*85.0)+0.24/(1.0+d*1570.0)+0.7*(1.0-smoothstep(0.000175,0.00024,d));
		c += vec3(0.91,0.95,1.0)*luna*noche*(1.0-0.94*nube)*smoothstep(0.84,0.97,-arco);
	}
	if (agua > 0.001) {
		vec2 baja = texture(nubes, uv+vec2(0.318,0.0)).rg;
		vec3 plomo = vec3(0.57,0.61,0.665)-0.17*s+0.24*(g-0.7)*nube+0.106*(baja.g-0.75)*baja.r;
		plomo *= 1.0-0.81*noche-0.35*tarde;
		c = mix(c, plomo+vec3(0.01,0.02,0.052)*noche, agua);
	}
	ALBEDO = c;
}
