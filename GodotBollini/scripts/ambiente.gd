extends Node

## Un día de lluvia elegido por decena. La partida conserva ese sorteo.
const RAIZ := "res://datos/clima/"
const RITMOS := [2.0, 8.0, 24.0]
const CLIMAS := ["auto", "lluvia", "seco"]
# Coordenadas de la traza del pasaje en el callejero de la edición web.
const TRAZA := [Vector2(2317.5,2033.5), Vector2(2399.8,1934.1), Vector2(2481.9,1835.0)]
var minutos := 18.0 * 60.0 + 42.0
var ritmo := 2.0
var lluvia := 0.0
var dia := 1
var indice := 0
var modo := "auto"
var silencio := false

var _juego
var _origen := Vector2.ZERO
var _tango: AudioStreamPlayer
var _copas: AudioStreamPlayer
var _boveda: MeshInstance3D
var _firmamento: ShaderMaterial
var _gotas: CPUParticles3D
var _material_gotas: StandardMaterial3D
var _espera := 0.0
var _ultimo_matiz := -1.0
var _antes_dentro := false
var _prueba := false
var _pasaje := false

func preparar(juego) -> void:
	_juego = juego
	_origen = Vector2(juego.calle.origin[0], juego.calle.origin[2])
	indice = randi_range(0,9)
	lluvia = 1.0 if _llueve() else 0.0
	_tango = _canal("pasaje")
	_copas = _canal("tertulia")
	_crear_cielo()
	_crear_gotas()
	_fijar_luz(true)

func guardar() -> Dictionary:
	return {"minutos":minutos, "ritmo":ritmo, "hoy":dia, "indice":indice,
			"modo":modo, "agua":lluvia, "silencio":silencio}

func restaurar(datos: Dictionary) -> void:
	minutos = clampf(float(datos.get("minutos",1122.0)), 0.0, 1439.9999)
	ritmo = float(datos.get("ritmo",2.0))
	if not ritmo in RITMOS:
		ritmo = 2.0
	dia = maxi(1,int(datos.get("hoy",1)))
	indice = clampi(int(datos.get("indice",randi_range(0,9))),0,9)
	modo = str(datos.get("modo","auto"))
	if not modo in CLIMAS:
		modo = "auto"
	lluvia = clampf(float(datos.get("agua",1.0 if _llueve() else 0.0)), 0.0, 1.0)
	silencio = bool(datos.get("silencio",silencio))
	AudioServer.set_bus_mute(0,silencio)
	_fijar_luz(true)

func hora() -> String:
	return "%02d:%02d" % [floori(minutos/60.0),floori(minutos)%60]

func tecla(codigo: int) -> void:
	match codigo:
		KEY_V:
			silencio = not silencio
			AudioServer.set_bus_mute(0,silencio)
			_juego._aviso("Sonido desactivado" if silencio else "Sonido activado")
		KEY_T:
			var destino := 420.0
			for valor in [420.0,780.0,1140.0,1380.0]:
				if valor > minutos + 1.0:
					destino = valor
					break
			if destino < minutos:
				_amanecer()
			minutos = destino
			_fijar_luz(true)
			_juego._aviso("Día %d   ·   %s   ·   %s" % [dia,hora(),"Lluvia" if _llueve() else "Sin lluvia"])
		KEY_Y:
			ritmo = RITMOS[(RITMOS.find(ritmo)+1)%RITMOS.size()]
			_juego._aviso("%s   ·   %d minutos de juego por segundo" % [hora(),int(ritmo)])
		KEY_L:
			modo = CLIMAS[(CLIMAS.find(modo)+1)%CLIMAS.size()]
			var tiempo := "Lluvia" if _llueve() else "Sin lluvia"
			_juego._aviso("Clima automático   ·   "+tiempo if modo == "auto" else tiempo)

func _amanecer() -> void:
	dia += 1
	if (dia-1)%10 == 0:
		indice = randi_range(0,9)

func _llueve() -> bool:
	return (dia-1)%10 == indice if modo == "auto" else modo == "lluvia"

func _distancia() -> float:
	var p: Vector3 = _juego.jugador.position
	var lugar := _origen + Vector2(p.x,p.z)
	var d := INF
	for i in 2:
		var cerca := Geometry2D.get_closest_point_to_segment(lugar,TRAZA[i],TRAZA[i+1])
		d = minf(d,lugar.distance_to(cerca))
	return d

func _canal(nombre: String) -> AudioStreamPlayer:
	var nodo := AudioStreamPlayer.new()
	nodo.name = nombre.capitalize()
	var mp3 := load(RAIZ + nombre + ".mp3") as AudioStreamMP3
	if mp3:
		mp3.loop = true
		nodo.stream = mp3
	nodo.volume_db = -70.0
	add_child(nodo)
	return nodo

func _fundir(nodo: AudioStreamPlayer, destino: float, dt: float) -> void:
	if nodo.stream == null:
		return
	if destino > 0.0 and not nodo.playing:
		nodo.play()
	if not nodo.playing:
		return
	var volumen := lerpf(db_to_linear(nodo.volume_db),destino,1.0-exp(-dt*3.2))
	nodo.volume_db = linear_to_db(maxf(volumen,0.0003))
	if destino == 0.0 and volumen < 0.001:
		nodo.stop()

func _crear_cielo() -> void:
	# Una bóveda fija en el mundo conserva el rumbo del sol al mover el ratón.
	_boveda = MeshInstance3D.new()
	_boveda.name = "Firmamento"
	var esfera := SphereMesh.new()
	esfera.height = 248.0
	esfera.radius = 124.0
	esfera.radial_segments = 48
	esfera.rings = 24
	_firmamento = ShaderMaterial.new()
	_firmamento.shader = load(RAIZ+"boveda.gdshader")
	_firmamento.set_shader_parameter("nubes",load(RAIZ+"celeste.png"))
	_firmamento.set_shader_parameter("ocaso",load(RAIZ+"cielo.webp"))
	_firmamento.render_priority = 15
	esfera.material = _firmamento
	_boveda.mesh = esfera
	_boveda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_boveda)

func _crear_gotas() -> void:
	_gotas = CPUParticles3D.new()
	_gotas.name = "Garua"
	_gotas.emitting = false
	_gotas.amount = 1150
	_gotas.fixed_fps = 40
	_gotas.lifetime = 0.71
	_gotas.local_coords = false
	_gotas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_gotas.emission_box_extents = Vector3(6.0,0.6,6.0)
	_gotas.direction = Vector3(0.065,-1.0,0.012)
	_gotas.spread = 1.1
	_gotas.gravity = Vector3(0,-2.0,0)
	_gotas.initial_velocity_min = 10.2
	_gotas.initial_velocity_max = 13.6
	_gotas.particle_flag_align_y = true
	_gotas.scale_amount_min = 0.65
	_gotas.scale_amount_max = 1.24
	_gotas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var trazo := QuadMesh.new()
	trazo.size = Vector2(0.009, 0.148)
	_material_gotas = StandardMaterial3D.new()
	_material_gotas.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material_gotas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material_gotas.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_material_gotas.billboard_keep_scale = true
	_material_gotas.cull_mode = BaseMaterial3D.CULL_DISABLED
	trazo.material = _material_gotas
	_gotas.mesh = trazo
	add_child(_gotas)

func _fijar_luz(forzar: bool) -> void:
	var h := minutos/60.0
	var t := PI * ((h-6.25)/10.8 if h<6.25 else ((h-6.25)/13.2 if h<19.45 else 1.0+(h-19.45)/10.8))
	var elevacion := sin(t)
	var luz := smoothstep(0.058,0.438,elevacion)
	var noche := 1.0-smoothstep(-0.185,0.05,elevacion)
	var tarde := maxf(0.0,1.0-luz-noche)
	var oscurece := noche > 0.5
	if _juego.noche != oscurece or forzar:
		_juego.noche = oscurece
		_juego._iluminar()
		forzar = true
	_firmamento.set_shader_parameter("mezcla",Vector3(luz,noche,tarde))
	_firmamento.set_shader_parameter("sol",Vector3(cos(t),0.828*elevacion,-0.56*elevacion).normalized())
	_firmamento.set_shader_parameter("agua",lluvia)
	_material_gotas.albedo_color = Color(0.81,0.87,0.97,lluvia*(0.31-0.10*noche))
	var ambiente: Environment = _juego.entorno
	var d := _distancia()
	_pasaje = d < (8.3 if _pasaje else 6.05)
	var bruma := 1.0-smoothstep(5.0,10.0,d)
	var opacidad := maxf(lluvia,bruma*(0.26+noche*0.49))
	ambiente.fog_enabled = not _juego.dentro
	ambiente.fog_depth_begin = lerpf(31.0,6.0,opacidad)
	ambiente.fog_depth_end = lerpf(100.0,56.0,opacidad)
	var tono := Color("c3cfdc").lerp(Color("dfaa8c"),tarde).lerp(Color("1d243b"),noche)
	ambiente.fog_light_color = tono.lerp(Color("79818f").lerp(Color("202637"),noche),lluvia*0.72)
	var matiz := clampf(noche + 0.44*tarde + 0.22*lluvia,0.0,1.0)
	if forzar or absf(matiz-_ultimo_matiz)>0.007:
		for ruta in ["Pasaje/Edificios","Pasaje/Veredas"]:
			var pieza := _juego.get_node_or_null(ruta) as MeshInstance3D
			if pieza and pieza.mesh:
				for i in pieza.mesh.get_surface_count():
					var mat := pieza.mesh.surface_get_material(i) as ShaderMaterial
					if mat:
						mat.set_shader_parameter("noche",matiz)
		_ultimo_matiz = matiz
	if _juego.ciudad:
		_juego.ciudad._luz(forzar)

func _process(dt: float) -> void:
	if _juego == null:
		return
	var detener: bool = _juego.en_menu or _juego.en_pausa or _juego.paso >= 0
	if _tango.playing:
		_tango.stream_paused = detener
	if _copas.playing:
		_copas.stream_paused = detener
	var dentro: bool = _juego.dentro
	if _juego.paso >= 0:
		if not _prueba:
			_prueba = true
			_gotas.emitting = false
			_gotas.hide()
			_boveda.hide()
			_juego.entorno.fog_depth_begin = 30.0
			_juego.entorno.fog_depth_end = 100.0
		return
	var cambio := _prueba or _antes_dentro != dentro
	_prueba = false
	_antes_dentro = dentro
	if _juego.libre():
		minutos += ritmo*dt
		if minutos >= 1440.0:
			minutos = fmod(minutos,1440.0)
			_amanecer()
		lluvia = move_toward(lluvia,1.0 if _llueve() else 0.0,dt*0.82)
	_espera -= dt
	if _espera<=0.0 or cambio:
		_espera = 0.15
		_fijar_luz(cambio)
	_boveda.visible = not dentro or _juego.jugador.position.z < -10.7
	if _boveda.visible:
		_boveda.position = _juego.ojos.global_position
	var precipita := lluvia > 0.01 and not dentro and not detener
	_gotas.visible = precipita
	if precipita:
		_gotas.position = _juego.ojos.global_position + Vector3(-0.36,4.65,0.0)
	_gotas.emitting = precipita
	if not detener:
		var sala := 0.46 if _juego.libre() else 0.19
		if _juego.jugador.position.z > -3.85 or _juego.jugador.position.z < -13.9:
			sala *= 0.61
		_fundir(_tango,0.31 if _pasaje and not dentro else 0.0,dt)
		_fundir(_copas,sala if dentro else 0.0,dt)

func _exit_tree() -> void:
	for canal in [_tango,_copas]:
		if canal and is_instance_valid(canal):
			canal.stream_paused = false
			canal.stop()
			canal.stream = null
