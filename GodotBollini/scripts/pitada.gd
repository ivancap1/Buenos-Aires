extends RefCounted
## Composición en la resolución nativa del juego. El índice, la palma,
## el pulgar, la manga y el papel giran alrededor de articulaciones distintas.
const MANO := preload("res://datos/pitada/mano.webp")
const MANGA := preload("res://datos/pitada/manga.webp")
const MAYOR := preload("res://datos/pitada/mayor.webp")
const INDICE := preload("res://datos/pitada/indice.webp")
const PULGAR := preload("res://datos/pitada/pulgar.webp")
const PAPEL := preload("res://datos/pitada/papel.webp")
const CENIZA := preload("res://datos/pitada/ceniza.webp")
const HALO := preload("res://datos/pitada/halo.webp")
const HUMO := preload("res://datos/pitada/humo.webp")
# Mantener el tiempo del inventario nativo. La coreografía de la web usaba 2,4 s.
const DURACION := 2.0
const GRADIENTE := Rect2(-1,-1,2,2)
var juego
var fase := 0.0
var marcha := 0.0

func iniciar(mundo) -> void:
	juego = mundo
	fase = 0.0
	marcha = 0.0

func avanzar(dt: float) -> void:
	if not is_instance_valid(juego):
		return
	var v: Vector3 = juego.jugador.velocity
	var rapidez := Vector2(v.x,v.z).length()
	fase += dt * rapidez * 3.0
	marcha = lerpf(marcha,minf(rapidez/2.25,1.5),1.0-exp(-9.0*dt))

func _tono() -> Color:
	if not is_instance_valid(juego):
		return Color.WHITE
	if juego.dentro:
		return Color(0.98,0.855,0.79)
	var clima = juego.get("ambiente")
	var oscuridad := 1.0 if juego.get("noche")==true else 0.0
	if clima:
		oscuridad = clampf(clima._ultimo_matiz,0.0,1.0)
	return Color.WHITE.lerp(Color(0.52,0.54,0.63),oscuridad)

func _mancha(c: CanvasItem, base: Transform2D, centro: Vector2, tam: Vector2, tinte: Color, angulo := 0.0) -> void:
	c.draw_set_transform_matrix(base * Transform2D(angulo,tam,0.0,centro))
	c.draw_texture_rect(HALO,GRADIENTE,false,tinte)

func dibujar(c: Control, n: int, restante: float) -> void:
	var u := (1.0-restante/DURACION)*2.40
	var ida := smoothstep(0.0,0.53,u)
	var vuelta := smoothstep(1.61,2.15,u)
	var boca := smoothstep(0.46,0.885,u)*(1.0-smoothstep(1.29,1.697,u))
	var calada := smoothstep(0.83,1.30,u)
	var brillo := smoothstep(0.81,1.05,u)*(1.0-smoothstep(1.21,1.58,u))
	var balanceo := marcha*(1.0-0.95*boca)
	var lado := sin(fase)*balanceo
	var trote := cos(2.0*fase)*balanceo
	var zoom := minf(c.size.y,c.size.x*1.12)
	if zoom < 1.0:
		return
	var boca_pantalla := Vector2(c.size.x*0.5,c.size.y)
	var x := lerpf(0.19+0.12*(1.0-ida)+0.086*vuelta,0.014,boca)+0.005*lado
	var y := 0.42-0.679*ida+0.203*boca+0.685*vuelta+0.011*trote
	var centro := boca_pantalla+Vector2(x,y)*zoom
	var angulo := -0.86+0.346*ida+0.398*boca-0.36*vuelta+0.02*lado
	var escala := zoom*(0.00087+0.000285*ida+0.00072*boca-0.00035*vuelta)
	var giro := -0.12*(1.0-ida)+0.115*boca+0.13*vuelta
	var largo := 218.0-39.0*(n-1+calada)
	var vertical := 1.0-0.27*boca
	var tono := _tono()
	var eje := Transform2D(angulo,Vector2.ONE*escala,0.0,centro)
	var pucho := eje * Transform2D(giro,Vector2(1,vertical),0.0,Vector2.ZERO)
	var punta := pucho * Vector2(0,-largo)

	if u < 2.15:
		var palma := eje * Transform2D(Vector2(1.0,-0.075*boca),Vector2(0.04*ida,1.0),Vector2.ZERO)
		c.draw_set_transform_matrix(palma)
		c.draw_texture_rect(MANO,Rect2(-106,-57,615,503),false,tono)
		c.draw_texture_rect(MAYOR,Rect2(-100,20,305,130),false,tono)
		c.draw_set_transform_matrix(palma * Transform2D(0.68-0.19*boca+0.11*vuelta,Vector2(303,239)))
		var extension := maxf(1.0,c.size.x/(zoom*3.2))
		c.draw_texture_rect(MANGA,Rect2(-41,-224,1680*extension,516),false,tono)

		# El filtro permanece en la pinza. El papel se recorta progresivamente
		# desde la brasa en vez de achicarse junto con el filtro.
		_mancha(c,pucho,Vector2(4,65),Vector2(19,65),Color("250e09a4"))
		c.draw_set_transform_matrix(pucho)
		var corte := -largo+7.0
		var rect := Rect2(-17,corte,34,81-corte)
		var region := Rect2(0,(corte+222.0)*5.0,170,rect.size.y*5.0)
		c.draw_texture_rect_region(PAPEL,rect,region,tono)
		var ceniza := Transform2D(giro+angulo,Vector2.ONE*escala,0.0,punta)
		c.draw_set_transform_matrix(ceniza)
		c.draw_texture_rect(CENIZA,Rect2(-18,-12,36,46),false,tono)
		var calor := 0.18+brillo*(0.74+0.06*sin(u*34.0))
		_mancha(c,ceniza,Vector2(0,20),Vector2(44,43),Color(1.0,0.25,0.01,calor*0.53))
		_mancha(c,ceniza,Vector2(0,20),Vector2(28,13),Color(1.0,0.37,0.0,calor))
		for j in 17:
			var celda := Vector2(-13+j*1.64,20.0+2.4*cos(j*11.0+u*3.0))
			var rojo := Color(1.0,0.43,0.045,calor) if j%3 else Color(1.0,0.88,0.58,calor)
			_mancha(c,ceniza,celda,Vector2(2.25,1.45+j%5),rojo)

		var indice := eje * Transform2D(-0.04+0.03*ida-0.06*boca,Vector2.ZERO)
		_mancha(c,indice,Vector2(12,47),Vector2(17,12),Color("270f09cd"))
		c.draw_set_transform_matrix(indice)
		c.draw_texture_rect(INDICE,Rect2(-85,-40,350,166),false,tono)
		var pulgar := eje * Transform2D(-0.105+0.136*ida+0.072*boca,Vector2(182,211)).translated_local(Vector2(-182,-211))
		_mancha(c,pulgar,Vector2(91,157),Vector2(114,56),Color("220b05bb"),0.62)
		c.draw_set_transform_matrix(pulgar)
		c.draw_texture_rect(PULGAR,Rect2(5,72,253,234),false,tono)
		if brillo>0.02:
			var reflejo := brillo*(1.0-smoothstep(65.0,163.0,largo))
			_mancha(c,eje,Vector2(6,2),Vector2(52,35),Color(1.0,0.39,0.14,reflejo*0.29))
		_mancha(c,ceniza,Vector2(0,14),Vector2(48,48),Color(1.0,0.32,0.08,0.08+brillo*0.25))

	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	# Hilo fino en ascenso y dos remolinos que dispersa la exhalación.
	if vuelta<1.0:
		for j in 13:
			var a := fmod(j/13.0+u*1.85,1.0)
			var r := zoom*(0.067*a+0.023)
			var dx := r*(0.21*sin(8.0*a+u*5.0)+0.16*sin(5.0*a-u*4.0))
			var pos := punta+Vector2(dx-r*0.5,-r*0.5-zoom*0.137*a)
			var alfa := 0.23*(1.0-a)*ida*(1.0-vuelta)
			c.draw_texture_rect(HUMO,Rect2(pos,Vector2(r,1.4*r)),false,Color(0.96,0.94,0.95,alfa))
	if u>1.37:
		for j in 22:
			var a := (u-1.37-0.016*j)/0.94
			if a<=0.0 or a>=1.0:
				continue
			var r := zoom*(0.112+a*(0.20+0.12*sin(j*24.0)))
			var dx := (0.13*sin(j*2.37+0.55)+0.13*cos(a*7.0+j*0.22)-0.15)*a
			var dy := (0.59+0.21*sin(j*18.0))*a+0.036*cos(j*4.0)
			var pos := boca_pantalla+zoom*Vector2(dx,-dy)-Vector2.ONE*r*0.5
			var alfa := 0.19*smoothstep(0.0,0.125,a)*pow(1.0-a,1.4)*(1.0-smoothstep(1.96,2.4,u))
			c.draw_texture_rect(HUMO,Rect2(pos,Vector2.ONE*r),false,Color(1.0,1.0,1.0,alfa))
