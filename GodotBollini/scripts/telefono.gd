extends Node
const Calles = preload("res://scripts/mapa_veredas.gd")
var red = Calles.new()
const Nav = preload("res://scripts/mapa_recorrido.gd")
const Vista = preload("res://scripts/mapa_pantalla.gd")
var juego
var vista
var capa: CanvasLayer
var abierto := false
var app := "inicio"
var dentro := false
var fijos := []
var mapa
var lugares: Dictionary = {}
var destino := ""
var elegido := ""
var ruta := PackedVector2Array()
var metros := 0.0
var anterior := Vector2.INF
var aviso := ""
var mini := true
var refresco := 0.0
var gesto: Tween
var progreso := 0.0
var mouse := Vector2.ZERO
var botones: Dictionary = {}
var fuera := false
var mapas := {}
var ultima := Vector2.INF
var rumbo := 500.0
var dedo := false
var ruta_calle := ""
var nombre_bici := "Bici · Pacheco"

func preparar(mundo) -> void:
	juego = mundo
	capa = CanvasLayer.new()
	capa.layer = 5
	add_child(capa)
	vista = Vista.new()
	vista.f = self
	capa.add_child(vista)
	vista.ciudad = load("res://datos/celu/ciudad.webp")
	vista.exterior = load("res://datos/celu/bollini.webp")
	vista.interior = load("res://datos/celu/la_dama.webp")
	_lugares()
	get_viewport().size_changed.connect(_ubicar)
	_ubicar()

func _ubicar() -> void:
	vista.size = get_viewport().get_visible_rect().size
	vista.queue_redraw()

func _lugares() -> void:
	dentro = juego.dentro
	lugares.clear()
	if dentro:
		for nombre in ["Zaguán","Barra","Piano","Patio","Cocina","El recorte"]:
			for v in juego.sala.vistas:
				if v.nombre == nombre:
					lugares[nombre]=Vector2(v.pos[0],v.pos[1])
	else:
		lugares["La Dama"] = Vector2(juego.calle.salida[0],juego.calle.salida[2])
		lugares["Kiosco 24 h"] = Vector2(19.63,-14.55)
		for k in juego.puntos_kiosco:
			if k.distance_to(lugares["Kiosco 24 h"]) < 4.0:
				lugares["Kiosco 24 h"]=k
		for q in [["Ochava","ochava"],["Balcones","balcones"],["Persianas","persianas"]]:
			var p: Array = juego.calle.sitios[q[1]]
			lugares[q[0]]=Vector2(p[0],p[2])
		lugares[nombre_bici] = Vector2(16.52,-36.65)
		lugares["Peña y Laprida"] = Vector2(203.0,251.36)
		lugares["Baldío de Peña"] = Vector2(53.8,142.8)
	fijos=lugares.keys()
	if not dentro:
		for q in elegidos:
			var xy = elegidos[q]
			if xy is Array and xy.size()==2 and not lugares.has(q):
				lugares[q] = Vector2(xy[0],xy[1])
	elegido = fijos[0]
	if not mapas.has(dentro):
		var nav = Nav.new()
		nav.preparar(dentro)
		mapas[dentro]=nav
	mapa=mapas[dentro]

func posicion() -> Vector2:
	var p: Vector3 = juego.jugador.position
	return Vector2(p.x,p.z)

func _process(dt: float) -> void:
	if not juego or not vista:
		return
	if dentro != juego.dentro:
		if not dentro:
			ruta_calle=destino if destino!="La Dama" else ""
		cancelar()
		_lugares()
		if not dentro and lugares.has(ruta_calle):
			seguir(ruta_calle)
		if app=="bici" or app=="mapa":
			app="mapa"
	capa.visible = juego.libre() and juego.paso<0 and (abierto or mini or progreso>0)
	if not capa.visible:
		return
	if abierto:
		vista.mano.avanzar(self,minf(dt,0.32))
		vista.queue_redraw()
	refresco-=dt
	if refresco>0:
		return
	refresco = 0.033 if abierto else 0.05
	var p := posicion()
	var extendido: bool = not dentro and (juego.urbano or maxf(absf(p.x),absf(p.y))>58.1)
	if fuera != extendido:
		fuera=extendido
		anterior=Vector2.INF
		ultima=Vector2.INF
		if fuera and destino=="":
			seguir("La Dama")
	if destino!="" and (p.distance_to(anterior)>(0.18 if dentro else 0.72)):
		_actualizar(p)
	var giro: float = juego.jugador.rotation.y
	if abierto or ultima.distance_squared_to(p)>0.001 or absf(rumbo-giro)>0.003:
		ultima=p
		rumbo=giro
		vista.queue_redraw()

func lejano(q: Vector2) -> bool:
	return not dentro and (fuera or maxf(absf(q.x),absf(q.y))>57.0)

func _actualizar(p: Vector2) -> void:
	anterior=p
	var meta: Vector2 = lugares[destino]
	if lejano(meta):
		ruta=red.camino(p,meta)
	else:
		ruta=mapa.calcular(p,meta)
	metros=0.0
	for i in range(1,ruta.size()):
		metros+=ruta[i-1].distance_to(ruta[i])
	if p.distance_to(meta) < (0.52 if dentro else 1.45):
		cancelar()
		aviso="Llegaste a destino"
	elif ruta.is_empty():
		aviso="Sin paso en este punto"
	else:
		aviso=""

func seguir(nombre: String) -> void:
	if not lugares.has(nombre):
		return
	red.anular()
	destino=nombre
	elegido=nombre
	_actualizar(posicion())
	vista.queue_redraw()

func cancelar() -> void:
	red.anular()
	destino=""
	ruta.clear()
	aviso=""
	metros=0

func alternar() -> void:
	if abierto:
		cerrar()
		return
	abierto=true
	vista.mano.alzar(self)
	app="inicio"
	if destino!="":
		elegido=destino
	mouse = get_viewport().get_mouse_position()
	capa.visible=true
	_animar(1.0)

func cerrar() -> void:
	if not abierto:
		return
	abierto=false
	dedo=false
	_animar(0.0)

func _animar(fin: float) -> void:
	if gesto:
		gesto.kill()
	gesto=create_tween()
	gesto.tween_method(_cuadro,progreso,fin,0.46 if abierto else 0.29).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if abierto else Tween.EASE_IN)

func _cuadro(v: float) -> void:
	progreso=v
	vista.queue_redraw()

func guardar() -> Dictionary:
	return {"destino":destino,"mini":mini,"calle":ruta_calle,"puntos":elegidos}

func restaurar(datos: Dictionary) -> void:
	if datos.get("puntos") is Dictionary: elegidos = datos.puntos
	cancelar()
	_lugares()
	mini=bool(datos.get("mini",true))
	ruta_calle=str(datos.get("calle",""))
	fuera=juego.urbano and not dentro
	if fuera and str(datos.get("destino",""))=="":
		seguir("La Dama")
	else:
		seguir(str(datos.get("destino","")))
	vista.queue_redraw()

func _bajar() -> void:
	cerrar()
	juego.jugador.usando_celu=false
	juego.jugador._capturar()

func _input(e: InputEvent) -> void:
	if not abierto or not capa.visible:
		return
	if e is InputEventKey and app=="buscar":
		get_viewport().set_input_as_handled()
		_escribir(e)
		return
	if e is InputEventKey and e.keycode == KEY_L and e.pressed:
		if not e.echo: vista.mano.secar()
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion:
		mouse=e.position
		if dedo:
			juego.jugador.rotation.y -= e.screen_relative.x*0.0022
			juego.ojos.rotation.x=clampf(juego.ojos.rotation.x-e.screen_relative.y*0.0022,-1.28,1.26)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		mouse=e.position
		vista.mano.demora=1.1
		if e.button_index==MOUSE_BUTTON_RIGHT:
			dedo=e.pressed
		if e.button_index!=MOUSE_BUTTON_LEFT or not e.pressed or progreso<0.95:
			return
		var p: Vector2 = vista.local(mouse)
		for id in botones:
			if botones[id].has_point(p):
				_pulsar(id)
				return
		if app=="mapa" and not fuera and Rect2(19,78,266,243).has_point(p):
			var mejor := 26.0
			for nombre in lugares:
				var d: float = vista.punto(lugares[nombre]).distance_to(p)
				if d<mejor:
					elegido=nombre
					mejor=d
		vista.queue_redraw()

func _pulsar(id: String) -> void:
	if app=="buscar": juego.jugador._activo=true
	if id.begins_with("ir_") and id!="ir_bici":
		_seleccionar(id.substr(3).to_int())
		return
	match id:
		"viaje": _saltar_a_marca()
		"buscar":
			app="buscar"
			consulta=""
			juego.jugador._activo=false
			_buscar()
		"bajar": _bajar()
		"inicio","mapa","bici","ajustes","reloj": app=id
		"audio": juego.ambiente.tecla(KEY_V)
		"hora": juego.ambiente.tecla(KEY_T)
		"ritmo": juego.ambiente.tecla(KEY_Y)
		"clima": juego.ambiente.tecla(KEY_L)
		"mini": mini=not mini
		"cancelar": cancelar()
		"seguir":
			seguir(elegido)
			if aviso=="": _bajar()
		"ir_bici":
			app="mapa"
			elegido=nombre_bici
		_:
			if lugares.has(id):
				elegido=id
				aviso=""
	vista.queue_redraw()

var consulta := ""
var resultados: Array = []
var agenda: Array = []
var elegidos := {}

func _buscar() -> void:
	resultados.clear()
	if agenda.is_empty():
		agenda = JSON.parse_string(FileAccess.get_file_as_string("res://datos/celu/agenda.json"))
	var s := consulta.to_lower().strip_edges().replace("á","a").replace("é","e").replace("í","i").replace("ó","o").replace("ú","u").replace("ñ","n").replace("ü","u")
	var partes := s.split(" ",false)
	var altura := 0
	if partes.size()>1 and partes[-1].is_valid_int():
		altura = partes[-1].to_int()
		partes.resize(partes.size()-1)
	var p := posicion()
	for q in agenda:
		var coincide := true
		if altura>0 and (altura<q[4] or altura>q[5]): continue
		for palabra in partes:
			if not palabra in q[1]:
				coincide = false
				break
		if not coincide: continue
		var pos := Vector2(q[2],q[3])
		resultados.append([str(q[0]),pos,p.distance_to(pos)])
	resultados.sort_custom(func(a,b): return a[2]<b[2])
	if resultados.size()>7: resultados.resize(7)
	vista.queue_redraw()

func _seleccionar(i: int) -> void:
	if i<0 or i>=resultados.size(): return
	var r: Array = resultados[i]
	var p: Vector2 = r[1]
	var nombre: String = str(r[0]).left(24)
	if maxf(absf(p.x),absf(p.y))>=55.8:
		var seguro: Vector3 = juego.ciudad.buscar_libre(Vector3(p.x,0,p.y))
		p = Vector2(seguro.x,seguro.z)
	elegido = nombre
	lugares[elegido] = p
	elegidos[elegido] = [p.x,p.y]
	app = "mapa"
	juego.jugador._activo = true
	aviso = ""
	vista.queue_redraw()

func _saltar_a_marca() -> void:
	var p: Vector2 = lugares[elegido]
	cancelar()
	_bajar()
	if dentro:
		for q in juego.sala.vistas:
			if q.nombre == elegido: juego._ubicar(true,q.pos)
	elif elegido=="La Dama":
		juego._reiniciar()
	elif elegido=="Kiosco 24 h":
		juego._detalle(Vector3(18.5561,0,-16.7358),-2.26265,-0.018)
	elif maxf(absf(p.x),absf(p.y))>=55.8:
		juego._ciudad(Vector3(p.x,0,p.y),juego.jugador.rotation.y,0.0)
	else:
		juego._detalle(Vector3(p.x,0,p.y),juego.jugador.rotation.y,0.0)
	juego.avisar(elegido)

func _escribir(e: InputEventKey) -> void:
	if not e.pressed: return
	if e.keycode == KEY_ESCAPE:
		_pulsar("mapa")
	elif e.keycode == KEY_BACKSPACE:
		consulta=consulta.left(-1)
		_buscar()
	elif e.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		_seleccionar(0)
	elif e.unicode>=32 and e.unicode<65535 and consulta.length()<24:
		consulta+=String.chr(e.unicode)
		_buscar()
