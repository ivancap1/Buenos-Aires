extends Node3D
## Sectores de 64 m. Fachadas y colisiones independientes del detalle instanciado.
## Coordenadas relativas al origen del pasaje, un metro por unidad.
const DIR := "res://datos/ciudad/"
const LADO := 64
const RADIO := 1500.0
const CENTRO := Vector2(12.5, -4.3)
const MARGEN := 1664
const ANCHO := 4 * MARGEN
const CAPA := 2
const CANTIDAD := 2
var kioscos: Array[Vector2] = []
var activo := false
var _juego
var _campo := PackedByteArray()
var _mapa := {}
var _alturas := PackedByteArray()
var _cargados := {}
var _cola: Array[Vector2i] = []
var _base := StaticBody3D.new()
var _ultimo := Vector2i(100,100)
var _fachada := ShaderMaterial.new()
var _pisos := ShaderMaterial.new()
var _noche := -1.0
var _agua := -1.0
var _modulos: Array = []
var _pasaje
var _pendientes: Array = []

func centro(juego) -> void:
	_pasaje = load("res://scripts/detalle_pasaje.gd").new()
	_pasaje.preparar(juego,_modulos[0])
	for modulo in _modulos:
		if modulo.has_method("centro"):
			modulo.centro(juego)
	_luz(true)


func preparar(juego) -> void:
	_juego = juego
	visible = false
	set_process(false)
	var f := FileAccess.open(DIR+"barrio.bin", FileAccess.READ)
	if not f:
		push_error("Faltan los sectores del barrio")
		return
	for n in f.get_32():
		kioscos.append(Vector2(f.get_float(),f.get_float()))
	var largo := f.get_32()
	var size := f.get_32()
	_alturas = f.get_buffer(size).decompress(largo,FileAccess.COMPRESSION_DEFLATE)
	assert(_alturas.size() == ANCHO * ANCHO / 8)
	for n in f.get_32():
		var k := Vector2i(_firmado(f.get_16()),_firmado(f.get_16()))
		var col := f.get_32()
		var cantidad := f.get_32()
		var longitud := f.get_32()
		_mapa[k] = [col,cantidad,longitud,f.get_position()]
		f.seek(f.get_position()+longitud)
	assert(f.get_position() == f.get_length())
	f.seek(0)
	_campo = f.get_buffer(f.get_length())
	f.close()
	_fachada.shader = load("res://scripts/ciudad.gdshader")
	_pisos.shader = load("res://scripts/ciudad_suelo.gdshader")
	for nombre in ["casas","pisos","altos","locales"]:
		_fachada.set_shader_parameter(nombre,load(DIR+nombre+".webp"))
	_fachada.set_shader_parameter("murales",load(DIR+"medianeras.webp"))
	var imagen := Image.new()
	if imagen.load_png_from_buffer(FileAccess.get_file_as_bytes(DIR+"calles.bin")) != OK:
		push_error("Falta la planta de las calles")
		return
	_pisos.set_shader_parameter("plano",ImageTexture.create_from_image(imagen))
	for archivo in ["alumbrado","arbolado","veredas","balcones","kioscos","obras","baldios","portales","manzanas"]:
		var modulo = load("res://scripts/"+archivo+".gd").new()
		modulo.preparar(self,imagen)
		_modulos.append(modulo)
	var piso := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * MARGEN * 2
	plano.subdivide_width = 24
	plano.subdivide_depth = 24
	plano.material = _pisos
	piso.mesh = plano
	piso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piso)
	_base.name = "SueloYPerimetro"
	_base.collision_layer = 0
	_base.collision_mask = 0
	add_child(_base)
	_colision(_base,WorldBoundaryShape3D.new())
	# Perímetro cerrado, para que no se pueda caer por el límite del mapa.
	var aristas := PackedVector3Array()
	for i in 160:
		var a := CENTRO + Vector2.from_angle(float(i) * TAU / 160.0) * RADIO
		var b := CENTRO + Vector2.from_angle(float(i+1) * TAU / 160.0) * RADIO
		var p := Vector3(a.x,-0.5,a.y)
		var q := Vector3(b.x,-0.5,b.y)
		var al := Vector3.UP * 7.0
		aristas.append_array(PackedVector3Array([p,q,q+al,p,q+al,p+al]))
	_limite(_base,aristas)

func _firmado(n: int) -> int:
	return n if n < 32768 else n - 65536

func _colision(cuerpo: StaticBody3D, forma: Shape3D) -> void:
	var col := CollisionShape3D.new()
	col.shape = forma
	cuerpo.add_child(col)

func _limite(cuerpo: StaticBody3D, puntos: PackedVector3Array) -> void:
	if puntos.is_empty():
		return
	var m := ConcavePolygonShape3D.new()
	m.backface_collision = true
	m.set_faces(puntos)
	_colision(cuerpo,m)

func _fraccion() -> float:
	if _juego.paso >= 0:
		return 1.0 if _juego.noche else 0.0
	var clima = _juego.get("ambiente")
	if clima and clima.get("_ultimo_matiz") != null and clima._ultimo_matiz >= 0.0:
		return clima._ultimo_matiz
	return 1.0 if _juego.noche else 0.0

func _luz(forzar := false) -> void:
	var valor := _fraccion()
	var ambiente = _juego.get("ambiente")
	var agua: float = ambiente.lluvia if ambiente else 0.0
	if forzar or not is_equal_approx(valor,_noche) or absf(agua-_agua)>0.005:
		_agua = agua
		for modulo in _modulos:
			modulo.iluminar(valor,agua)
		if _pasaje:
			_pasaje.iluminar(valor,agua)
		_pisos.set_shader_parameter("lluvia",agua)
		_noche = valor
		_pisos.set_shader_parameter("noche",valor)
		_fachada.set_shader_parameter("noche",valor)
		_fachada.set_shader_parameter("lluvia",agua)

func activar(on: bool, centro: Vector3) -> void:
	activo = on
	visible = on
	set_process(on)
	_base.collision_layer = CAPA if on else 0
	for nodo in _cargados.values():
		nodo.collision_layer = CAPA if on else 0
	if on:
		_luz()
		_actualizar(centro,true)

func _process(_dt: float) -> void:
	if not activo:
		return
	_actualizar(_juego.jugador.position,false)
	# Las celdas vecinas entran antes de que la cámara alcance sus colisiones.
	if not _cola.is_empty():
		_agregar(_cola.pop_front(),true)
	# Generar por etapas los extras del anillo exterior sin retrasar la colisión.
	var inicio := Time.get_ticks_usec()
	while not _pendientes.is_empty() and Time.get_ticks_usec() - inicio < 1550:
		var tarea: Array = _pendientes.front()
		var k: Vector2i = tarea[0]
		if not _cargados.has(k):
			_pendientes.pop_front()
			continue
		var paso: int = tarea[3]
		_modulos[paso].agregar(_cargados[k],k,tarea[1],tarea[2])
		tarea[3] = paso + 1
		if paso+1 == _modulos.size():
			_pendientes.pop_front()

func _actualizar(pos: Vector3, inicial: bool) -> void:
	var c := Vector2i(floori(pos.x/LADO),floori(pos.z/LADO))
	if not inicial and c == _ultimo:
		return
	_ultimo = c
	_cola.clear()
	for k in _cargados.keys():
		var v: Vector2i = (k - c).abs()
		if maxi(v.x,v.y)>CANTIDAD:
			var nodo: StaticBody3D = _cargados[k]
			nodo.collision_layer = 0
			nodo.queue_free()
			_cargados.erase(k)
	_pendientes = _pendientes.filter(func(t): return _cargados.has(t[0]))
	for r in CANTIDAD+1:
		for x in range(-r,r+1):
			for z in range(-r,r+1):
				if maxi(absi(x),absi(z)) != r:
					continue
				var k := c+Vector2i(x,z)
				if _cargados.has(k) or not _mapa.has(k):
					continue
				if inicial and r<2:
					_agregar(k)
				else:
					_cola.append(k)
	_cola.sort_custom(func(a,b):
		var p := Vector2(pos.x,pos.z)
		return p.distance_squared_to(Vector2(a)*LADO+Vector2(32,32)) < p.distance_squared_to(Vector2(b)*LADO+Vector2(32,32)))

func _agregar(k: Vector2i, diferir := false) -> void:
	if _cargados.has(k):
		return
	var info: Array = _mapa[k]
	var col: int = info[0]
	var n: int = info[1]
	var datos := _campo.slice(info[3],info[3]+info[2]).decompress(n*14,FileAccess.COMPRESSION_DEFLATE)
	if datos.size()!=n*14:
		push_error("No se pudo descomprimir la cuadra")
		return
	var vertices := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var indices := PackedInt32Array()
	var puntos := PackedVector3Array()
	vertices.resize(n*4)
	uv.resize(n*4)
	uv2.resize(n*4)
	indices.resize(n*6)
	puntos.resize(col*6)
	var caras := 0
	for i in n:
		var t := i*14
		var tipo := datos[t+12]
		# Los planos de objetos sustituidos por geometría no forman parte del muro.
		if tipo==20 or tipo==23 or tipo==29 or tipo==37 or tipo==38 or tipo==28:
			continue
		var v := caras*4
		var b := caras*6
		var x := datos.decode_s16(t)*0.01
		var z := datos.decode_s16(t+2)*0.01
		var u := datos.decode_s16(t+4)*0.01
		var w := datos.decode_s16(t+6)*0.01
		var alto := datos.decode_u16(t+8)*0.01
		var bajo := datos.decode_u16(t+10)*0.01
		if i < col:
			var p := Vector3(x,-0.22,z)
			var q := Vector3(u,-0.22,w)
			var altura := Vector3.UP*minf(4.0,alto+0.22)
			puntos[i*6]=p
			puntos[i*6+1]=q
			puntos[i*6+2]=q+altura
			puntos[i*6+3]=p
			puntos[i*6+4]=q+altura
			puntos[i*6+5]=p+altura
		# Conservar las colisiones aunque se sustituya el frente por una malla.
		if tipo==22 or tipo==24 or (tipo>=31 and tipo<=33) or tipo==42:
			continue
		caras += 1
		var fase := Vector2(tipo,datos[t+13]/255.0)
		var ancho := 1.0
		var pisos := 1.0
		var umbral := 0.0
		if tipo<=12:
			ancho = maxf(1.0,roundf(Vector2(x-u,z-w).length()/6.8))
			pisos = maxf(1.0,roundf(alto/3.3))
			# Calzar el final del local con el vuelo real del primer balcón.
			# UV.y=1 en el friso. La altura se calcula como en puente/balcones.py.
			if tipo>=1 and alto>=6.71 and pisos>1.0 and bajo==0.0:
				var frente := maxf(4.06,alto/pisos+0.05)
				var paso_piso := (alto-frente)/(pisos-1.0)
				if frente-0.731*paso_piso/3.34<3.31:
					frente = 3.32+0.731*paso_piso/3.34
					paso_piso = (alto-frente)/(pisos-1.0)
				if paso_piso>=2.4048:
					umbral = 1.0-frente/paso_piso
					fase.x += frente/16.0

		if bajo>3.21 and bajo<3.23 and tipo<=13:
			# Sobre la abertura del local, continuar directamente con la cornisa.
			umbral = 1.-.84*(pisos-1.)/(alto-4.06) if alto>6.7 else .80
			fase.y = -fase.y
			fase.x = tipo + 4.06/16.0
		vertices[v] = Vector3(x,bajo,z)
		vertices[v+1] = Vector3(u,bajo,w)
		vertices[v+2] = Vector3(u,alto,w)
		vertices[v+3] = Vector3(x,alto,z)
		if tipo == 40:
			var dir := Vector3(w-z,0.0,x-u).normalized()*alto
			vertices[v].y = 0.009
			vertices[v+1].y = 0.009
			vertices[v+2] = vertices[v+1]+dir
			vertices[v+3] = vertices[v]+dir
			ancho = maxf(3.0,roundf(Vector2(x-u,z-w).length()/0.86))
		uv[v] = Vector2(0,umbral)
		uv[v+1] = Vector2(ancho,umbral)
		uv[v+2] = Vector2(ancho,pisos)
		uv[v+3] = Vector2(0,pisos)
		uv2[v] = fase
		uv2[v+1] = fase
		uv2[v+2] = fase
		uv2[v+3] = fase
		indices[b] = v
		indices[b+1] = v+1
		indices[b+2] = v+2
		indices[b+3] = v
		indices[b+4] = v+2
		indices[b+5] = v+3
	var celda := StaticBody3D.new()
	celda.name = "Cuadra_%d_%d" % [k.x,k.y]
	celda.collision_layer = CAPA
	celda.collision_mask = 0
	celda.position = Vector3(k.x*LADO,0,k.y*LADO)
	if caras > 0:
		vertices.resize(caras*4)
		uv.resize(caras*4)
		uv2.resize(caras*4)
		indices.resize(caras*6)
		var malla := ArrayMesh.new()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		arrays[Mesh.ARRAY_INDEX] = indices
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		malla.surface_set_material(0,_fachada)
		var modelo := MeshInstance3D.new()
		modelo.mesh = malla
		modelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		celda.add_child(modelo)
	_limite(celda,puntos)
	add_child(celda)
	_cargados[k]=celda
	if diferir:
		_pendientes.append([k,datos,n,0])
	else:
		for modulo in _modulos:
			modulo.agregar(celda,k,datos,n)

func libre_en(x: float, z: float) -> bool:
	if Vector2(x,z).distance_squared_to(CENTRO) > (RADIO-1.6)*(RADIO-1.6):
		return false
	if _alturas.is_empty():
		return false
	var k := roundi((z+MARGEN)*2)*ANCHO+roundi((x+MARGEN)*2)
	for j in [-ANCHO,0,ANCHO]:
		for i in [-1,0,1]:
			var n: int = k + i + j
			if _alturas[n >> 3] & (1 << (n & 7)):
				return false
	return true

func buscar_libre(pos: Vector3) -> Vector3:
	var p := CENTRO + (Vector2(pos.x,pos.z)-CENTRO).limit_length(RADIO-2.0)
	if libre_en(p.x,p.y):
		return Vector3(p.x,0.04,p.y)
	for i in range(1,120):
		var r := i*0.5
		var cuantos := maxi(16,i*3)
		for j in cuantos:
			var v := p+Vector2.from_angle(float(j)/cuantos*TAU)*r
			if libre_en(v.x,v.y):
				return Vector3(v.x,0.04,v.y)
	return Vector3(0.265,0.04,0.264)

func puntos_cercanos(pos:Vector3) -> Array[Vector2]:
	var cercanos: Array[Vector2] = []
	var p := Vector2(pos.x,pos.z)
	for q in kioscos:
		if q.distance_squared_to(p) < 160.0*160.0:
			cercanos.append(q)
	return cercanos
