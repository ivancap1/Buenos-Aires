extends RefCounted
## Los troncos, raíces y copas comparten un atlas. Instanciamos por modelo y
## sector para que el motor descarte manzanas completas fuera de cámara.
const DIR := "res://datos/arbolado/"
const TAM := 64
var _modelos: Array[ArrayMesh] = []
var _detalle: ArrayMesh
var _mapa: Image
var _material := ShaderMaterial.new()
var _sombra := PlaneMesh.new()
var _penumbra := ShaderMaterial.new()

func preparar(_ciudad, plano: Image) -> void:
	_mapa = plano
	_material.shader = load("res://scripts/arbolado.gdshader")
	_material.set_shader_parameter("atlas",load(DIR+"especies.webp"))
	_penumbra.shader = load("res://scripts/arbol_sombra.gdshader")
	_sombra.size = Vector2(5.6,5.6)
	_sombra.material = _penumbra
	var f := FileAccess.open(DIR+"modelos.bin",FileAccess.READ)
	if not f:
		push_error("Faltan los modelos del arbolado")
		return
	for i in f.get_32():
		_modelos.append(_leer(f))
	_detalle = _leer(f)
	assert(f.get_position() == f.get_length())
	f.close()

func _leer(f: FileAccess) -> ArrayMesh:
	var n := f.get_32()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = f.get_buffer(n*12).to_vector3_array()
	a[Mesh.ARRAY_TEX_UV] = f.get_buffer(n*8).to_vector2_array()
	a[Mesh.ARRAY_TEX_UV2] = f.get_buffer(n*8).to_vector2_array()
	var indices := PackedInt32Array()
	for i in range(0,n,4):
		indices.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))
	a[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	m.surface_set_material(0,_material)
	return m

func iluminar(noche: float, lluvia: float) -> void:
	_material.set_shader_parameter("noche",noche)
	_material.set_shader_parameter("lluvia",lluvia)
	_penumbra.set_shader_parameter("intensidad",lerpf(0.31,0.13,maxf(noche,lluvia)))

func centro(juego) -> void:
	if not _detalle:
		return
	var vegetacion := MeshInstance3D.new()
	vegetacion.name = "HojarascaYBrotes"
	vegetacion.mesh = _detalle
	vegetacion.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	juego.get_node("Pasaje").add_child(vegetacion)

# Hallar la tangente de la calle sin asumir que la trama está orientada al norte.
# El mapa tiene un píxel por metro y usa el valor 80 para la calzada.
func _cordon(pos: Vector2) -> Vector2:
	var p := pos + Vector2(_mapa.get_size()) * 0.5
	var centro_px := Vector2i(p.round())
	# El modelo cero es el único que no tiene borde de cemento.
	if _mapa.get_pixelv(centro_px).r8 == 160:
		return Vector2.ZERO
	var normal := Vector2.ZERO
	var distancia2 := 16.0
	for j in range(-3,4):
		for i in range(-3,4):
			var v := centro_px + Vector2i(i,j)
			if _mapa.get_pixelv(v).r8 == 80:
				var d := Vector2(v)-p
				var d2 := d.length_squared()
				distancia2 = minf(distancia2,d2)
				normal += d * maxf(0.0,15.0-d2)
	# Reducir el ancho en las ochavas para no pisar el asfalto.
	return Vector2(PI*0.5-normal.angle(),clampf((sqrt(distancia2)-0.48)/0.63,0.71,1.08))

func agregar(nodo: StaticBody3D, k: Vector2i, datos: PackedByteArray, cantidad: int) -> void:
	if _modelos.is_empty():
		return
	var grupos := {}
	var sombra := []
	var otra_cara := false
	for i in cantidad:
		var t := i*14
		if datos[t+12] != 20:
			continue
		# Cada árbol de la versión anterior eran dos caras cruzadas contiguas.
		otra_cara = not otra_cara
		if not otra_cara:
			continue
		var x := (datos.decode_s16(t)+datos.decode_s16(t+4))*0.005
		var z := (datos.decode_s16(t+2)+datos.decode_s16(t+6))*0.005
		var alto := datos.decode_u16(t+8)*0.01
		var pos := Vector2(k*TAM)+Vector2(x,z)
		var semilla := hash(Vector2i((pos*100.0).round()))
		var id := semilla % _modelos.size()
		var cordon := _cordon(pos)
		var giro := cordon.x+PI*((semilla>>8)&1)
		var escala := Vector3(0.94+((semilla>>10)&15)*0.012,alto/9.0,0.87+((semilla>>14)&15)*0.013)
		if cordon.y == 0.0:
			id = 0
			giro = (semilla%360)*PI/180.0
		else:
			escala.z = minf(escala.z,cordon.y)
		var base := Basis(Vector3.UP,giro).scaled_local(escala)
		if not grupos.has(id):
			grupos[id] = []
		grupos[id].append(Transform3D(base,Vector3(x,0,z)))
		sombra.append(Transform3D(base,Vector3(x,0.004,z)))
	for id in grupos:
		_instanciar(nodo,_modelos[id],grupos[id],149.0,"Arbolado"+str(id))
	if not sombra.is_empty():
		_instanciar(nodo,_sombra,sombra,80.0,"SombraDeCopas")

func _instanciar(nodo: Node3D, modelo: Mesh, posiciones: Array, alcance: float, nombre: String) -> void:
	var lote := MultiMesh.new()
	lote.transform_format = MultiMesh.TRANSFORM_3D
	lote.mesh = modelo
	lote.instance_count = posiciones.size()
	for i in posiciones.size():
		lote.set_instance_transform(i,posiciones[i])
	var instancia := MultiMeshInstance3D.new()
	instancia.name = nombre
	instancia.multimesh = lote
	instancia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instancia.visibility_range_end = alcance
	instancia.visibility_range_end_margin = 6.0
	nodo.add_child(instancia)
