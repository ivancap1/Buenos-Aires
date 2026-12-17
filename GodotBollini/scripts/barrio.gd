extends Node3D
## La ciudad comparte origen con Bollini. El bar usa un sistema local propio.
@onready var jugador := $Jugador as CharacterBody3D
@onready var ojos := $Jugador/Camara as Camera3D
@onready var entorno := $Ambiente.environment as Environment
var calle: Dictionary
var sala: Dictionary
var dentro := false
var noche := false
var cartel: Label
var panel: Label
var accion: Label
var inicio: Label
var pie: Label
var restante := 0.0
var refresco := 0.0
var placa := ""
var paso := -1
var comienzo := 0
var ultimo := 0
var muestras := PackedFloat32Array()
var retorno: Dictionary
var yaw_base := 0.0
var modos := ["Pasaje Bollini", "Ochava", "Balcones", "Zaguán", "Barra"]
var sincronizacion: DisplayServer.VSyncMode
var resultado := ""

const Partida := preload("res://scripts/partida.gd")
const Portada := preload("res://scripts/inicio.gd")
var charlas
var ambiente
var telefono
var pianista
var lionel
var ciudad
var vendedor
var archivo
var en_menu := false
var en_pausa := false
var urbano := false
var modal := false
var puntos_kiosco: Array[Vector2] = []
var centro_kioscos := Vector3.INF
var pausa: CanvasLayer
var detener: Button
var info_pausa: Label
var libreta := 6.0
var elevaciones: PackedFloat32Array
var limites: PackedByteArray
var mobiliario: Array
var listo := false
var antes_del_corte := 0.0
var escritorio := DisplayServer.get_name() != "headless"

func _agregar(nombre: String):
	var componente = load("res://scripts/"+nombre+".gd").new()
	componente.name = nombre.capitalize()
	add_child(componente)
	componente.preparar(self)
	return componente

func _arranque() -> void:
	limites = FileAccess.get_file_as_bytes("res://datos/limites.bin")
	mobiliario = JSON.parse_string(FileAccess.get_file_as_string("res://datos/obstaculos.json"))
	ciudad = _agregar("ciudad")
	_kioscos()
	ambiente = _agregar("ambiente")
	ciudad.centro(self)
	lionel = _agregar("lionel")
	telefono = _agregar("telefono")
	pianista = _agregar("pianista")
	charlas = _agregar("charlas")
	archivo = _agregar("archivo")
	vendedor = _agregar("vendedor")
	_preparar_pausa()
	var datos: Dictionary = get_tree().get_meta("partida_bollini",{})
	if get_tree().has_meta("partida_bollini"):
		get_tree().remove_meta("partida_bollini")
	Partida.restaurar(self,datos)
	listo = true
	if escritorio:
		jugador._capturar()
		if datos.is_empty() or datos.get("importada",false): _guardar()
	_aviso(("PARTIDA CARGADA     ·     "+ambiente.hora()) if not datos.is_empty() else "PASAJE BOLLINI     ·     RECOLETA",4.5)
	pie.text = "E   Interactuar      ·      M   Celular      ·      I   Rendimiento      ·      P   Pausa      ·      F1   Controles"
	pie.show()

func libre() -> bool:
	return listo and not modal and not en_pausa and not en_menu and paso < 0

func avisar(texto: String, tiempo: float = 2.4) -> void:
	_aviso(texto,tiempo)

func bloquear(valor: bool) -> void:
	modal = valor
	lionel.hablar(valor and dentro and charlas.modo=="lionel")
	accion.hide()
	jugador.process_mode = Node.PROCESS_MODE_DISABLED if valor else Node.PROCESS_MODE_INHERIT
	if valor:
		jugador._liberar()
		restante = 0
		inicio.hide()
		pie.hide()
	else:
		ojos.current = true
		jugador._capturar()
		_guardar()

func _movil() -> void:
	telefono.alternar()
	jugador.usando_celu = telefono.abierto
	if telefono.abierto:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		jugador._activo = true
		accion.hide()
	else:
		jugador._capturar()

func _guardar() -> bool:
	if not escritorio or not listo or paso>=0 or modal or en_menu: return false
	libreta = 6.0
	return Partida.grabar(self)

func _notification(evento: int) -> void:
	if evento == NOTIFICATION_WM_CLOSE_REQUEST and listo: _guardar()

func _preparar_pausa() -> void:
	pausa = CanvasLayer.new()
	pausa.layer = 22
	add_child(pausa)
	var fondo := ColorRect.new()
	pausa.add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.color = Color("090e13cd")
	var centro := CenterContainer.new()
	fondo.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fila := VBoxContainer.new()
	centro.add_child(fila)
	fila.add_theme_constant_override("separation",11)
	var marca := TextureRect.new()
	marca.texture = load("res://datos/portada/vivir-su-vida.webp")
	marca.custom_minimum_size = Vector2(380,174)
	marca.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	marca.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fila.add_child(marca)
	info_pausa = Label.new()
	info_pausa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_pausa.add_theme_color_override("font_color",Color("ffdfad"))
	fila.add_child(info_pausa)
	detener = Portada.boton("Seguir jugando",_pausar)
	fila.add_child(detener)
	fila.add_child(Portada.boton("Guardar partida",func(): info_pausa.text = "Partida guardada" if _guardar() else "No se pudo guardar"))
	fila.add_child(Portada.boton("Volver al Pasaje Bollini",func(): _pausar(); _reiniciar()))
	fila.add_child(Portada.boton("Guardar y volver al menú",_volver_menu))
	pausa.hide()

func _volver_menu() -> void:
	if escritorio and not _guardar():
		info_pausa.text = "No se pudo guardar la partida"
		return
	en_menu = true
	get_tree().change_scene_to_file("res://inicio.tscn")

func _pausar() -> void:
	if modal or paso>=0: return
	if telefono.abierto: _movil()
	en_pausa = not en_pausa
	pausa.visible = en_pausa
	jugador.process_mode = Node.PROCESS_MODE_DISABLED if en_pausa else Node.PROCESS_MODE_INHERIT
	if en_pausa:
		accion.hide()
		info_pausa.text = "Día %d    ·    %s    ·    $%d" % [ambiente.dia,ambiente.hora(),charlas.caja.plata]
		jugador._liberar()
		detener.grab_focus()
		_guardar()
	else:
		jugador._capturar()

func _kioscos() -> void:
	centro_kioscos = jugador.position
	puntos_kiosco = [Vector2(19.6277,-14.5495)]
	puntos_kiosco.append_array(ciudad.puntos_cercanos(jugador.position))

func _ciudad(p: Vector3, yaw: float, pitch: float) -> void:
	dentro = false
	urbano = true
	$Pasaje.hide()
	$LaDama.hide()
	$Pasaje/Relieve.collision_layer = 0
	$LaDama/Piso.collision_layer = 0
	jugador.activar_exterior(true)
	jugador.collision_mask = 2
	var destino: Vector3 = ciudad.buscar_libre(p)
	ciudad.activar(true,destino)
	jugador.ubicar(destino,yaw,pitch)
	_kioscos()
	_iluminar()
	accion.hide()
	antes_del_corte = 1.0

func _despejado(x: float, z: float) -> bool:
	if maxf(absf(x),absf(z)) >= 57.6: return false
	for d in [Vector2.ZERO, Vector2(0.29,0),Vector2(-0.29,0),Vector2(0,0.29),Vector2(0,-0.29)]:
		if limites[floori((z+d.y+72)*4)*576+floori((x+d.x+72)*4)]!=0: return false
	for q in mobiliario:
		if Vector2(x,z).distance_squared_to(Vector2(q[0],q[1])) < (q[2]+0.29)**2: return false
	return true

func _detalle(p: Vector3, yaw: float, pitch: float) -> void:
	var x := p.x
	var z := p.z
	if not _despejado(x,z):
		var ok := false
		for j in range(1,26):
			for i in 20:
				var angulo := TAU * i/20.0
				x = p.x + cos(angulo)*j*0.32
				z = p.z + sin(angulo)*j*0.32
				if _despejado(x,z):
					ok=true
					break
			if ok: break
		if not ok:
			_reiniciar()
			return
	var y := elevaciones[roundi((z+72)*4)*577+roundi((x+72)*4)]
	_ubicar(false,[x,y,z,yaw,pitch])
	antes_del_corte = 1.0

func _cambiar_sector(dt: float) -> void:
	if dentro or not libre(): return
	var p := jugador.position
	antes_del_corte = maxf(0.0,antes_del_corte-dt)
	var d := maxf(absf(p.x),absf(p.z))
	if urbano and centro_kioscos.distance_squared_to(p) > 60.0*60.0: _kioscos()
	if antes_del_corte>0.0: return
	if not urbano and d>55.8:
		_ciudad(p,jugador.rotation.y,ojos.rotation.x)
	elif urbano and d<49.0:
		_detalle(p,jugador.rotation.y,ojos.rotation.x)
		_aviso("PASAJE BOLLINI    ·    RECOLETA")
	if p.y < -5.0: _reiniciar()

func _ready() -> void:
	calle = JSON.parse_string(FileAccess.get_file_as_string("res://datos/calle.json"))
	sala = JSON.parse_string(FileAccess.get_file_as_string("res://datos/sala.json"))
	var mapa := HeightMapShape3D.new()
	var alturas := FileAccess.get_file_as_bytes("res://datos/suelo.bin").to_float32_array()
	assert(alturas.size() == 577*577)
	elevaciones = alturas.duplicate()
	mapa.map_width = 577
	mapa.map_depth = 577
	for i in alturas.size():
		alturas[i] *= 4.0
	mapa.map_data = alturas
	$Pasaje/Relieve/Superficie.shape = mapa
	placa = RenderingServer.get_video_adapter_name()
	if placa.is_empty():
		placa = "Sin ventana gráfica"
	panel = _etiqueta(0,0,22,20,15)
	cartel = _etiqueta(0.5,0.16,0,0,16)
	accion = _etiqueta(0.5,0.74,0,0,18)
	inicio = _etiqueta(0.5,1,0,-64,16)
	pie = _etiqueta(0.5,1,0,-18,14)
	jugador.connect("volver",_reiniciar)
	_reiniciar()
	_arranque()

func _etiqueta(ax: float, ay: float, x: float, y: float, talla: int) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if ax == 0 else HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color",Color("f7e5b8"))
	l.add_theme_font_size_override("font_size",talla)
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color(0.035,0.067,0.073,0.89)
	caja.set_corner_radius_all(4)
	caja.content_margin_left = 16
	caja.content_margin_right = 16
	caja.content_margin_top = 9
	caja.content_margin_bottom = 9
	caja.border_width_bottom = 2
	caja.border_color = Color("ac8044")
	l.add_theme_stylebox_override("normal",caja)
	$Interfaz.add_child(l)
	l.anchor_left = ax
	l.anchor_right = ax
	l.anchor_top = ay
	l.anchor_bottom = ay
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN if ax == 1 else (Control.GROW_DIRECTION_BOTH if ax != 0 else Control.GROW_DIRECTION_END)
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN if ay == 1 else Control.GROW_DIRECTION_END
	l.offset_left = x
	l.offset_right = x
	l.offset_top = y
	l.offset_bottom = y
	l.hide()
	return l

func _aviso(t: String, segundos: float = 2.4) -> void:
	inicio.text = t
	inicio.show()
	restante = segundos
	pie.hide()

func _reiniciar() -> void:
	if paso >= 0:
		_fin(false)
	_ubicar(false,calle.inicio)

func _ubicar(en_bar: bool, pose: Array) -> void:
	if urbano:
		ciudad.activar(false,Vector3.ZERO)
		urbano = false
	jugador.collision_mask = 1
	dentro = en_bar
	$Pasaje.visible = not dentro
	$LaDama.visible = dentro
	$Pasaje/Relieve.collision_layer = 0 if dentro else 1
	$LaDama/Piso.collision_layer = 1 if dentro else 0
	jugador.activar_exterior(not dentro)
	if dentro:
		jugador.ubicar(Vector3(pose[0],0.012,pose[1]),-float(pose[2]),pose[3])
	else:
		jugador.ubicar(Vector3(pose[0],pose[1]+0.045,pose[2]),pose[3],pose[4])
	if listo and not dentro: _kioscos()
	_iluminar()
	accion.hide()

func _iluminar() -> void:
	var cielo := entorno.sky.sky_material as ProceduralSkyMaterial
	cielo.sky_top_color = Color("080e23") if noche else Color("386da4")
	cielo.sky_horizon_color = Color("29334b") if noche else Color("e3deca")
	cielo.ground_horizon_color = cielo.sky_horizon_color
	$Sol.visible = not noche
	entorno.fog_enabled = not dentro
	entorno.fog_light_color = Color("1d243b") if noche else Color("c3cfdc")
	for pieza in [$Pasaje/Edificios, $Pasaje/Veredas]:
		var m: Mesh = pieza.mesh
		for n in m.get_surface_count():
			var mat := m.surface_get_material(n) as ShaderMaterial
			mat.set_shader_parameter("noche", 1.0 if noche else 0.0)

	if ciudad and paso >= 0:
		ciudad._luz(true)

func _cerca() -> bool:
	var p := jugador.position
	if dentro:
		return absf(p.x)<0.68 and p.z > -2.12
	return Vector2(p.x,p.z).distance_to(Vector2(calle.puerta[0],calle.puerta[1])) < 2.95

func _puerta() -> void:
	if not _cerca():
		return
	if dentro:
		_ubicar(false,calle.salida)
		_aviso("PASAJE BOLLINI")
	else:
		_ubicar(true,sala.inicio)
		_aviso("LA DAMA DE BOLLINI")

func _indicio() -> String:
	if not libre() or telefono.abierto: return ""
	if dentro:
		var papel: String = archivo.aviso()
		if not papel.is_empty(): return papel
	var pista: String = charlas.aviso()
	if not pista.is_empty(): return pista
	if _cerca():
		return "E    Salir al pasaje" if dentro else "E    Entrar a La Dama"
	if urbano and Vector2(jugador.position.x-12.5,jugador.position.z+4.3).length()>1480.0:
		return "Límite del barrio     ·     R   Volver al pasaje"
	return ""

func _interactuar() -> void:
	if not libre() or telefono.abierto: return
	if dentro and not archivo.aviso().is_empty(): archivo.interactuar()
	elif not charlas.aviso().is_empty(): charlas.interactuar()
	else: _puerta()

# Atajo opcional de revisión, igual que las vistas 1 a 9.
const VISTAS_BARRIO := [
	[189.0033,237.318,-.6202,0.0],
	[53.80,142.8,-.63,-.04],
	[71.922,-10.06,2.901,-.018],
	[211.289,259.384,2.5378,.04],
	[216.851,240.833,-2.3942,.04],
	[-605.642,554.987,3.1372,.474],
	[-207.467,461.118,-.0523,.4285],
	[393.665,691.514,-2.5587,.3216],
	[698.056,-32.778,-1.7444,.3634]
]
var vista_barrio := 0

func _unhandled_input(evento: InputEvent) -> void:
	if not (evento is InputEventKey and evento.pressed and not evento.echo): return
	if not listo or en_menu or modal: return
	var k: int = evento.keycode
	if en_pausa:
		if k in [KEY_P,KEY_ESCAPE]: _pausar()
		return
	if k == KEY_I:
		panel.visible = not panel.visible
		refresco = 0.0
	if paso >= 0:
		if k in [KEY_B,KEY_ESCAPE,KEY_R]: _fin(false)
		return
	if k==KEY_M or (telefono.abierto and k==KEY_ESCAPE):
		_movil()
		return
	if k in [KEY_P,KEY_ESCAPE]:
		_pausar()
		return
	if telefono.abierto: return
	match k:
		KEY_G:
			var v := get_window()
			v.mode = Window.MODE_WINDOWED if v.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		KEY_E: _interactuar()
		KEY_F: charlas.tecla(k)
		KEY_T,KEY_V,KEY_Y,KEY_L: ambiente.tecla(k)
		KEY_B: _prueba()
		KEY_F2:
			var vista: Array = VISTAS_BARRIO[vista_barrio]
			vista_barrio = (vista_barrio+1)%VISTAS_BARRIO.size()
			_ciudad(Vector3(vista[0],0.,vista[1]),vista[2],vista[3])
		KEY_F1:
			_aviso("WASD   Caminar    ·    Ratón   Mirar    ·    Mayús   Correr    ·    Espacio   Saltar    ·    E   Usar\nM   Celular    ·    F   Fumar    ·    R   Volver al pasaje    ·    P   Pausa    ·    G   Pantalla completa\nT   Hora    ·    Y   Ritmo    ·    L   Lluvia    ·    V   Sonido    ·    I   FPS    ·    B   Medición\n1 a 9   Vistas del barrio y del bar     ·     F2   Otras cuadras",9.0)
		KEY_R,KEY_1: _reiniciar()
		KEY_2: _ubicar(false,calle.sitios.ochava)
		KEY_3: _ubicar(false,calle.sitios.balcones)
		KEY_4: _ubicar(true,sala.inicio)
		KEY_5: _ubicar(true,sala.barra)
		KEY_6: _detalle(Vector3(18.5561,0,-16.7358),-2.26265,-0.018)
		KEY_7:
			_ciudad(Vector3(203,0,251.36),-1.03,0.02)
			_aviso("PEÑA Y LAPRIDA")
		KEY_8:
			_ciudad(Vector3(53.8,0,142.8),-0.63,-0.04)
			_aviso("PEÑA     ·     RECOLETA")
		KEY_9: _ubicar(true,sala.vistas[10].pos)

var tiempo_pista := 0.0
func _process(dt: float) -> void:
	if not listo or en_pausa or en_menu: return
	if restante>0:
		restante -= dt
		if restante <= 0:
			inicio.hide()
			pie.hide()
	if paso>=0:
		_medir()
	elif libre():
		_cambiar_sector(dt)
		libreta -= dt
		if libreta <= 0 and escritorio and jugador.is_on_floor(): _guardar()
		tiempo_pista -= dt
		if tiempo_pista<=0:
			tiempo_pista = 0.07
			var pista := _indicio()
			if accion.text != pista: accion.text = pista
			accion.visible = not pista.is_empty()
	refresco -= dt
	if panel.visible and refresco<=0:
		refresco = 0.35
		var tam := get_window().size
		panel.text = "%s\n%d × %d   ·   %d FPS   ·   %d envíos de dibujo" % [placa,tam.x,tam.y,Engine.get_frames_per_second(),int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]
		if not resultado.is_empty():
			panel.text += "\n" + resultado

func _prueba() -> void:
	retorno = {"urbano":urbano,"dentro":dentro,"p":jugador.position,"y":jugador.rotation.y,"v":ojos.rotation.x,"noche":noche}
	jugador.process_mode = Node.PROCESS_MODE_DISABLED
	sincronizacion = DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	muestras.clear()
	resultado = ""
	paso = 0
	panel.show()
	cartel.show()
	restante = 0
	inicio.hide()
	pie.hide()
	_tramo()

func _tramo() -> void:
	var tomas := [calle.inicio,calle.sitios.ochava,calle.sitios.balcones,sala.inicio,sala.barra]
	noche = paso == 2
	_ubicar(paso>=3,tomas[paso])
	yaw_base = jugador.rotation.y
	comienzo = Time.get_ticks_usec()
	ultimo = comienzo
	cartel.text = "%d / 5    ·    %s" % [paso+1,modos[paso]]

func _medir() -> void:
	if not get_window().has_focus() and DisplayServer.get_name() != "headless":
		_fin(false)
		return
	var ahora := Time.get_ticks_usec()
	var tiempo := (ahora-comienzo)/1000000.0
	jugador.rotation.y = yaw_base + 0.44*sin(tiempo*PI*0.5)
	# Excluir los primeros 400 ms de cada cambio de cámara.
	if ultimo - comienzo >= 400000:
		muestras.append((ahora-ultimo)*0.001)
	ultimo = ahora
	if tiempo >= 4.0:
		paso += 1
		if paso == 5:
			_fin(true)
		else:
			_tramo()

func _fin(completa: bool) -> void:
	paso = -1
	cartel.hide()
	DisplayServer.window_set_vsync_mode(sincronizacion)
	jugador.process_mode = Node.PROCESS_MODE_INHERIT
	noche = retorno.noche
	if retorno.urbano:
		_ciudad(retorno.p,retorno.y,retorno.v)
	else:
		_ubicar(retorno.dentro,sala.inicio if retorno.dentro else calle.inicio)
		jugador.ubicar(retorno.p,retorno.y,retorno.v)
	if completa and muestras.size() > 1:
		var suma := 0.0
		for ms in muestras:
			suma += ms
		muestras.sort()
		resultado = "Prueba de 5 vistas    ·    %.1f FPS promedio    ·    P95 %.1f ms" % [1000.0*muestras.size()/maxf(suma,0.01),muestras[floori((muestras.size()-1)*0.95)]]
		refresco = 0.0
		if DisplayServer.get_name() != "headless":
			print(placa," · ", get_window().size," · ",resultado)
	else:
		_aviso("Medición interrumpida")
