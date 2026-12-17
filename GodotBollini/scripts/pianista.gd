extends Node
## Lautaro. El reloj de juego mide la sobremesa y el reloj de audio las dos tomas.
## Posiciones de teclado de digitacion.js y curva de turno.js, ambas de la v32.
const ETAPAS := ["primera","ida","barra","vuelta","segunda","final"]
const DURACIONES := [33.665,10.75,0.0,14.63,40.335,0.0]
const ROPA := Color("762e36")
const RIBETE := Color("4c202a")
const LINO := Color("e4c595")
const BRONCE := Color("e8ac54")
const PIEL := Color("c68964")
const MEJILLA := Color("ba7151")
const PELO := Color("42231c")
const OJO := Color("1d161c")
const PANTALON := Color("322a35")
const CUERO := Color("532f29")
const SILLA := Vector3(6.24,0,-3)
const TOMAS := ["res://datos/recital/piano-sano.mp3","res://datos/recital/piano-tarde.mp3"]
var juego
var posturas: PackedVector3Array
var etapa := 0
var t := 0.0
var total := 0.0
var minutos := 0.0
var activo := false
var _figura := Node3D.new()
var _voz := AudioStreamPlayer3D.new()
var _tomas: Array[AudioStream] = []
var _ovalos: MultiMesh
var _tubos: MultiMesh
var _n := 0
var _k := 0
var _tiempo_dibujo := 0.0
var _tiempo_audio := 0.0
var _cuerpo := StaticBody3D.new()

func preparar(padre) -> void:
	juego = padre
	posturas = FileAccess.get_file_as_bytes("res://datos/recital/posturas.bin").to_vector3_array()
	assert(posturas.size() == 21669)
	add_child(_figura)
	_figura.name = "Lautaro"
	_figura.visible = false
	_figura.add_child(_cuerpo)
	_cuerpo.collision_mask = 0
	_cuerpo.collision_layer = 0
	var contorno := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.height = 1.45
	capsula.radius = 0.175
	contorno.shape = capsula
	contorno.position.y = 0.8
	_cuerpo.add_child(contorno)
	# Las formas comparten geometría y un único material de luz cálida.
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode unshaded;
void fragment(){
	vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	float lampara = max(0.0,dot(n,normalize(vec3(-0.39,0.72,0.51))));
	vec3 col = COLOR.rgb * vec3(1.08,0.98,0.94) * (0.67 + 0.46 * lampara);
	col += COLOR.rgb * vec3(0.24,0.03,0.22) * max(0.0,-n.z);
	ALBEDO = col;
}
"""
	var esfera := SphereMesh.new()
	esfera.radial_segments = 14
	esfera.rings = 8
	esfera.radius = 1.0
	esfera.height = 2.0
	esfera.material = mat
	var tubo := CylinderMesh.new()
	tubo.radial_segments = 12
	tubo.top_radius = 0.87
	tubo.bottom_radius = 1.0
	tubo.height = 1.0
	tubo.material = mat
	_ovalos = _lote(esfera,175)
	_tubos = _lote(tubo,96)
	add_child(_voz)
	_voz.position = Vector3(6.77,0.88,-3.0)
	_voz.unit_size = 4.8
	_voz.volume_db = -6.0
	_voz.max_db = -4
	_voz.max_distance = 24
	for ruta in TOMAS:
		_tomas.append(load(ruta) as AudioStream)

func _lote(malla: Mesh, cantidad: int) -> MultiMesh:
	var inst := MultiMeshInstance3D.new()
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lote := MultiMesh.new()
	lote.transform_format = MultiMesh.TRANSFORM_3D
	lote.use_colors = true
	lote.mesh = malla
	lote.instance_count = cantidad
	lote.visible_instance_count = 0
	lote.custom_aabb = AABB(Vector3(-1.3,-0.2,-1.3), Vector3(2.6,2.5,2.6))
	inst.multimesh = lote
	_figura.add_child(inst)
	return lote

func guardar() -> Dictionary:
	return {"etapa":ETAPAS[etapa], "t":t, "total":total, "minutos":minutos, "activo":activo}

func restaurar(datos: Dictionary) -> void:
	_voz.stop()
	etapa = maxi(0,ETAPAS.find(datos.get("etapa","primera")))
	t = clampf(float(datos.get("t",0)),0,86400)
	total = maxf(t,float(datos.get("total",0)))
	minutos = clampf(float(datos.get("minutos",0)),0.0,120.0)
	activo = bool(datos.get("activo",false))
	_tiempo_dibujo = 1.0
	_tiempo_audio = 0.0
	_figura.visible = false
	_cuerpo.collision_layer = 0

func _avanzar(delta: float, ritmo: float) -> void:
	total += delta
	t += delta
	if etapa == 5:
		return
	if etapa == 2:
		minutos += delta * ritmo
		if minutos >= 120.0:
			t = (minutos-120.0)/maxf(ritmo,0.001)
			minutos = 120.0
			etapa = 3
	elif t >= DURACIONES[etapa]:
		t -= DURACIONES[etapa]
		etapa += 1
		if etapa == 2:
			minutos = t * ritmo

func _process(delta: float) -> void:
	if juego == null:
		return
	var mostrar: bool = juego.dentro and juego.paso < 0
	if not juego.libre():
		if juego.paso >= 0:
			_figura.hide()
			_cuerpo.collision_layer = 0
		_voz.stream_paused = true
		return
	if mostrar:
		activo = true
	if not activo:
		return
	_avanzar(delta,float(juego.ambiente.ritmo))
	_tiempo_audio -= delta
	var cancion := etapa == 0 or etapa == 4
	if not mostrar or not cancion:
		if _voz.playing or _voz.stream_paused:
			_voz.stop()
	elif cancion:
		var toma := _tomas[0 if etapa == 0 else 1]
		if _voz.stream != toma:
			_voz.stream = toma
		_voz.stream_paused = false
		if not _voz.playing or (_tiempo_audio <= 0 and absf(_voz.get_playback_position()-t)>0.29):
			_voz.play(t)
		if _tiempo_audio<=0:
			_tiempo_audio = 0.5
	if not mostrar:
		_figura.hide()
		_cuerpo.collision_layer = 0
		return
	_tiempo_dibujo += delta
	var lejano := _figura.position.distance_squared_to(juego.jugador.position) > 26.0
	var espera := 0.10 if etapa == 5 and t>2 else (0.039 if lejano else 0.022)
	if _figura.visible and _tiempo_dibujo < espera:
		return
	_tiempo_dibujo = 0
	_figura.show()
	_cuerpo.collision_layer = 1
	_posar()

func _ovo(centro: Vector3, r: Vector3, c: Color, giro: Basis = Basis.IDENTITY) -> void:
	_ovalos.set_instance_transform(_n,Transform3D(giro.scaled_local(r),centro))
	_ovalos.set_instance_color(_n,c)
	_n += 1

func _tubo(a: Vector3,b: Vector3,r: float,c: Color) -> void:
	var eje := b-a
	var alto := eje.length()
	if alto < 0.00001:
		return
	var y := eje/alto
	var x := y.cross(Vector3.BACK if absf(y.z)<0.95 else Vector3.UP).normalized()
	var z := x.cross(y)
	_tubos.set_instance_transform(_k,Transform3D(Basis(x*r,eje,z*r),(a+b)*0.5))
	_tubos.set_instance_color(_k,c)
	_k += 1

func _articulacion(inicio: Vector3, final: Vector3, polo: Vector3, a: float, b: float) -> Vector3:
	var eje := (final-inicio).normalized()
	var largo := clampf(inicio.distance_to(final),absf(a-b)+0.00001,a+b)
	var v := (largo*largo+a*a-b*b)/(2.0*largo)
	return inicio + eje*v + polo.slide(eje).normalized() * sqrt(maxf(0.0,a*a-v*v))

func _punto(f: float) -> Vector3:
	var i := clampf(f,0,1)*320
	var j := mini(floori(i),319)
	return posturas[j].lerp(posturas[j+1],i-j)

func _dedo(bis: bool, segundo: float, i: int) -> Vector3:
	var f := clampf(segundo*24,0,968.99 if bis else 807.99)
	var j := (10029 if bis else 321)+floori(f)*12+i
	return posturas[j].lerp(posturas[j+12],f-floorf(f))

func _posar() -> void:
	_n = 0
	_k = 0
	var sentarse := 0.0
	var caminar := 0.0
	var paso := 0.0
	var barra := 0.0
	var vaso := 0.0
	var cantina := minutos/120.0
	var mareo := sin(total*2.17)+0.42*sin(total*3.9)
	var pos := SILLA
	var angulo := PI*0.5
	var bis := etapa == 4
	var arcada := t-24.165 if bis else (12.0 if etapa == 5 else -20.0)
	var nauseas := smoothstep(-0.15,0.5,arcada)*(1.0-smoothstep(2.17,2.91,arcada))
	var agotado := smoothstep(0,1.6,t) if etapa == 5 else 0.0
	var musica := 0.0
	var reloj := t
	if etapa in [0,4]:
		musica = (1.0-nauseas)*(1.0-smoothstep(DURACIONES[etapa]-0.47,DURACIONES[etapa],t))
	if etapa == 1 or etapa == 3:
		var ida := etapa == 1
		var demora := 1.55 if ida else 0.75
		var seg := 8.65 if ida else 12.4
		var f := clampf((t-demora)/seg,0,1)
		if not ida:
			f += 0.005*sin(8.0*PI*f)+0.003*sin(18.0*PI*f)
			musica = smoothstep(14.27,14.63,t)
			bis = true
			reloj = 0.0
		var punto := _punto(f if ida else 1.0-f)
		paso = f * (21.0 if ida else 26.0) * PI
		caminar = smoothstep(0,0.45,f*seg)*smoothstep(0,0.45,(1.0-f)*seg)
		sentarse = smoothstep(0.23,1.15,t) if ida else 1.0-smoothstep(13.46,14.55,t)
		angulo = lerp_angle(PI*0.5 if ida else PI*1.5,punto.z+(0.0 if ida else PI),smoothstep(1.03,2.14,t) if ida else smoothstep(0,1.07,t))
		angulo = lerp_angle(angulo,PI*1.5 if ida else PI*0.5,smoothstep(9.84,10.66,t) if ida else smoothstep(12.48,13.59,t))
		pos = SILLA.lerp(Vector3(punto.x,0,punto.y),sentarse)
		var deriva := caminar * (0.016*sin(paso)+0.055*cantina*sin(paso*0.39))
		pos += Vector3(cos(angulo),0,sin(angulo))*deriva
		barra = smoothstep(10.17,10.72,t) if ida else 1.0-smoothstep(0,0.6,t)
	elif etapa == 2:
		pos = Vector3(0.4,0,-7.7)
		angulo = PI*1.5
		barra = 1.0
		sentarse = 1.0
		var ronda := fmod(t,7.41)
		vaso = smoothstep(1.16,2.29,ronda)*(1.0-smoothstep(3.42,4.54,ronda))*smoothstep(0,3,120.0-minutos)
	_figura.position = pos
	_figura.rotation.y = -angulo
	var vaiven := sin(paso)*caminar
	var altura := 0.593 + 0.345*sentarse+0.012*caminar*cos(2.0*paso)
	var pelvis := Vector3(0,altura,-0.012-0.057*sin(PI*sentarse))
	var lateral := 0.014*vaiven+musica*0.015*sin(3.2*t)+cantina*(0.03*mareo+0.034*barra*sin(total*1.38))+0.29*nauseas
	var cuerpo := Basis.from_euler(Vector3(-0.056-0.167*(1.0-sentarse)+0.2*vaso+0.22*nauseas-0.23*agotado,0.13*vaiven+0.055*cantina*mareo,-lateral/0.53))
	var hombros := pelvis+cuerpo*Vector3(0,0.472+0.004*sin(total*2.64)-0.035*cantina-0.051*agotado,0)
	var cuello := hombros+cuerpo*Vector3(0,0.068,-0.021)
	var cabeza := cuello+cuerpo*Vector3(0,0.126+0.009*musica*sin(7.9*t),-0.025)
	var giro := cuerpo*Basis.from_euler(Vector3(-0.13-0.17*musica-0.69*nauseas+0.45*vaso-0.17*agotado+0.04*sin(total*6),0.13*sin(1.4*total)+0.18*cantina*sin(1.1*total),0.025*mareo))
	_torso(pelvis,hombros,cuello,cabeza,cuerpo)
	_cara(cabeza,giro,vaso,nauseas)
	var boca := cabeza+giro*Vector3(0,-0.048,-0.099)
	var borde := Vector3(0.16,1.282,-0.546).lerp(boca+Vector3(0.01,0,-0.023),vaso)
	var fondo := borde + Vector3(0.11*vaso,-cos(1.48*vaso),-sin(1.48*vaso))*0.148
	if barra>0.01:
		_tubo(fondo,borde,0.044,Color("a66430"))
		_tubo(fondo,fondo.lerp(borde,0.12),0.046,Color("b99f81"))
		_tubo(fondo.lerp(borde,0.93),borde,0.048,Color("edd6aa"))
	for lado in [-1.0,1.0]:
		_pierna(lado,pelvis,sentarse,caminar,paso,cantina)
		var apoyo := hombros+cuerpo*Vector3(lado*0.179,0.0,0.0)
		var mano := Vector3(lado*0.166,0.696,-0.238).lerp(Vector3(lado*0.236,altura-0.09,-0.059+lado*0.18*vaiven),sentarse)
		var asir := borde.lerp(fondo,0.56)+Vector3(0.047,-0.01,0.046) if lado>0.0 else Vector3(-0.216,1.177,-0.49)
		mano = mano.lerp(asir,barra)
		mano = mano.lerp(Vector3(0.257 if lado>0.0 else 0.021,0.785,-0.235),nauseas)
		_brazo(lado,apoyo,mano,barra,bis,reloj,musica)
	if arcada > 0.58:
		_arcada(boca,arcada)
	_ovalos.visible_instance_count = _n
	_tubos.visible_instance_count = _k

func _torso(p: Vector3,h: Vector3,cuello: Vector3,cabeza: Vector3,eje: Basis) -> void:
	_ovo(p,Vector3(0.165,0.108,0.123),PANTALON)
	_ovo(p.lerp(h,0.17),Vector3(0.171,0.051,0.129),CUERO,eje)
	_ovo(p.lerp(h,0.40),Vector3(0.176,0.208,0.126),RIBETE,eje)
	_ovo(p.lerp(h,0.68),Vector3(0.212,0.196,0.134),ROPA,eje)
	_ovo(h+eje*Vector3(0,-0.045,-0.064),Vector3(0.092,0.104,0.064),LINO,eje)
	_tubo(cuello+Vector3.DOWN*0.08,cabeza,0.067,PIEL)
	_ovo(cuello+eje*Vector3(0,-0.029,0),Vector3(0.102,0.043,0.085),LINO,eje)
	var nudo := h+eje*Vector3(0,0.008,-0.119)
	for s in [-1.0,1.0]:
		_ovo(nudo+eje*Vector3(0.033*s,0,0),Vector3(0.029,0.023,0.014),Color("184745"),eje)
		var solapa := h+eje*Vector3(0.086*s,0.02,-0.085)
		_tubo(solapa,h+eje*Vector3(0,-0.168,-0.126),0.017,RIBETE)
		_tubo(solapa,h+eje*Vector3(0,-0.157,-0.14),0.0034,BRONCE)
	_ovo(nudo,Vector3(0.016,0.016,0.016),Color("215a4d"),eje)
	for i in 4:
		var boton := h+eje*Vector3(0,-0.184-i*0.055,-0.13+i*0.002)
		_ovo(boton,Vector3(0.009,0.009,0.005),BRONCE,eje)

func _cara(c: Vector3,q: Basis,sorbo: float,mareo: float) -> void:
	# Personaje ficticio de sienes despejadas, bigote retorcido y raya al costado.
	_ovo(c,Vector3(0.11,0.145,0.114),PIEL,q)
	_ovo(c+q*Vector3(0,-0.062,-0.018),Vector3(0.087,0.081,0.09),PIEL,q)
	_ovo(c+q*Vector3(0,0.059,0.025),Vector3(0.117,0.111,0.116),PELO,q)
	_ovo(c+q*Vector3(0,0.015,0.086),Vector3(0.094,0.104,0.054),PELO,q)
	for i in 6:
		var m := float(i)/5.0
		var mechon := c+q*Vector3(-0.047+m*0.076,0.103+0.033*m,-0.045)
		_ovo(mechon,Vector3(0.067,0.036,0.073-0.01*m),PELO.lightened(0.014*(i%3)),q*Basis(Vector3.BACK,0.39))
	var parpadeo := clampf(1.0-12.0*absf(fmod(total,4.7)-1.72),0.0,1.0)
	var luz := 1.0-maxf(0.96*parpadeo,0.91*mareo)
	_ovo(c+q*Vector3(0,-0.053,-0.107),Vector3(0.027,0.005+0.013*mareo+0.006*sorbo,0.008),Color("5d2724"),q)
	_ovo(c+q*Vector3(0,0.003,-0.111),Vector3(0.015,0.043,0.022),PIEL,q)
	_ovo(c+q*Vector3(0,-0.021,-0.125),Vector3(0.021,0.017,0.022),MEJILLA,q)
	for s in [-1.0,1.0]:
		_ovo(c+q*Vector3(s*0.107,-0.005,0.006),Vector3(0.021,0.036,0.019),MEJILLA,q)
		_ovo(c+q*Vector3(s*0.099,0.043,-0.013),Vector3(0.017,0.06,0.047),PELO,q)
		_ovo(c+q*Vector3(s*0.104,0.024,-0.02),Vector3(0.014,0.049,0.024),Color("79594a"),q)
		var ojo := c+q*Vector3(s*0.041,0.018,-0.104)
		_ovo(ojo,Vector3(0.021,0.009*luz,0.006),Color("dfc399"),q)
		_ovo(ojo+q*Vector3(0,0,-0.005),Vector3(0.008,0.009*luz,0.004),OJO,q)
		_tubo(ojo+q*Vector3(-s*0.022,0.017,-0.004),ojo+q*Vector3(s*0.025,0.025,0.018),0.007,PELO)
		var bigote := c+q*Vector3(s*0.024,-0.038,-0.11)
		_ovo(bigote,Vector3(0.031,0.012,0.011),PELO,q*Basis(Vector3.BACK,-s*0.19))
		_tubo(bigote+q*Vector3(s*0.021,-0.004,0),bigote+q*Vector3(s*0.039,0.007,0.01),0.005,PELO)

func _pierna(s: float,p: Vector3,de_pie: float,marcha: float,paso: float,alcohol: float) -> void:
	var cadera := p+Vector3(s*0.087,-0.005,0)
	var oscilacion := s*sin(paso)
	var avance := marcha*asin(0.99*oscilacion)*(0.508-0.098*alcohol)/PI
	var alza := marcha*maxf(0,s*cos(paso))
	var sentado := Vector3(0.117*s,0.084,-0.402-0.055*s)
	var pie := sentado.lerp(Vector3(0.09*s,0.083+0.079*alza*alza,-avance),de_pie*(1.72-0.72*de_pie))
	var rodilla := _articulacion(cadera,pie,Vector3(s*0.09,0,-1),0.443,0.433)
	_tubo(cadera,rodilla,0.086,PANTALON)
	_ovo(rodilla,Vector3(0.076,0.071,0.074),PANTALON)
	_tubo(rodilla,pie,0.072,PANTALON)
	var punta := pie+Vector3(0,-0.026,-0.066)
	_ovo(punta,Vector3(0.067,0.053,0.14),CUERO)
	_ovo(punta+Vector3.DOWN*0.037,Vector3(0.069,0.019,0.146),OJO)
	for i in 3:
		var lazo := punta+Vector3(0,0.046+0.002*i,0.013-0.02*i)
		_tubo(lazo+Vector3.LEFT*0.031,lazo+Vector3.RIGHT*0.031,0.003,BRONCE)

func _brazo(s: float,h: Vector3,mano: Vector3,barra: float,bis: bool,reloj: float,musica: float) -> void:
	var i := 0 if s<0 else 6
	var muneca := mano.lerp(_dedo(bis,reloj,i),musica)
	var codo := _articulacion(h,muneca,Vector3(s*0.43,-1.0,0.69),0.313,0.282)
	_ovo(h,Vector3(0.083,0.078,0.083),LINO)
	_tubo(h,codo,0.078,LINO)
	_ovo(codo,Vector3(0.066,0.066,0.066),LINO)
	_tubo(codo,muneca,0.047,PIEL)
	_tubo(codo,codo.lerp(muneca,0.35),0.065,LINO)
	_tubo(codo.lerp(muneca,0.23),codo.lerp(muneca,0.345),0.067,Color("b89172"))
	_tubo(codo.lerp(muneca,0.25),codo.lerp(muneca,0.32),0.069,LINO)
	_ovo(muneca,Vector3(0.036,0.031,0.032),PIEL)
	var abajo := Vector3(0,-0.059,-0.029).lerp(Vector3(-s*0.019,0,-0.057),barra)
	var centro := muneca+abajo.lerp(Vector3(0,-0.01,-0.043),musica)
	_ovo(centro,Vector3(0.047,0.039-0.014*musica,0.051),PIEL)
	for j in 5:
		var nudillo := centro+Vector3((j-2)*0.018*s,-0.014,-0.022)
		var reposo := nudillo+Vector3(-s*0.012,-0.041,0.0).lerp(Vector3(-s*0.033,0,-0.02),barra)
		var extremo := reposo.lerp(_dedo(bis,reloj,i+j+1),musica)
		var falange := nudillo.lerp(extremo,0.56)+Vector3.UP*0.014*musica
		_tubo(nudillo,falange,0.009,PIEL)
		_tubo(falange,extremo,0.008,PIEL)
		_ovo(extremo,Vector3.ONE*0.007,PIEL)

func _arcada(boca: Vector3,tiempo: float) -> void:
	var color := Color("84592e")
	for i in 49:
		var arranque := 0.61+i*0.025
		var dt := tiempo-arranque
		if dt<=0 or dt>0.47 or (arranque>1.09 and arranque<1.38):
			continue
		var gota := boca+Vector3(0.7+0.31*sin(i*8.5),-1.46-4.905*dt,0.08+0.31*sin(i*0.37))*dt
		if gota.y>0.02:
			_ovo(gota,Vector3(0.011,0.038,0.012),color.lightened(0.03*(i%3)))
	var r := smoothstep(0.89,1.92,tiempo)
	if r>0.01:
		for i in 10:
			var p := Vector3(0.67+0.139*sin(i*3.3),0.005,0.06+0.123*cos(i*5.9))
			_ovo(p,Vector3(0.083*r,0.006,0.058*r),color.darkened(0.23))

func _exit_tree() -> void:
	if _voz and is_instance_valid(_voz):
		_voz.stream_paused = false
		_voz.stop()
		_voz.stream = null
