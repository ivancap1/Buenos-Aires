extends RefCounted
## Los anclajes se calculan al exportar a partir de la planta de las calles y
## la ocupación de las parcelas. En juego sólo se leen las manzanas visibles.
const DIR := "res://datos/balcones/"
const REGISTRO := 17
const ALTURA := 3.34
var _sectores := {}
var _datos := PackedByteArray()
var _modelos: Array[ArrayMesh] = []
var _material := ShaderMaterial.new()

func preparar(_ciudad, _plano: Image) -> void:
	_material.shader = load("res://scripts/balcon.gdshader")
	_material.set_shader_parameter("atlas",load(DIR+"forja.webp"))
	var archivo := FileAccess.open(DIR+"modelos.bin", FileAccess.READ)
	if not archivo:
		push_error("Faltan los modelos de los balcones")
		return
	while archivo.get_position() < archivo.get_length():
		var n := archivo.get_32()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = archivo.get_buffer(n*12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = archivo.get_buffer(n*8).to_vector2_array()
		a[Mesh.ARRAY_TEX_UV2] = archivo.get_buffer(n*8).to_vector2_array()
		a[Mesh.ARRAY_COLOR] = archivo.get_buffer(n*16).to_color_array()
		var indices := PackedInt32Array()
		for i in range(0,n,4):
			indices.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))
		a[Mesh.ARRAY_INDEX] = indices
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		m.surface_set_material(0,_material)
		_modelos.append(m)
	archivo.close()
	_datos = FileAccess.get_file_as_bytes(DIR+"frentes.bin")
	var p := 0
	while p < _datos.size():
		var k := Vector2i(_datos.decode_s16(p),_datos.decode_s16(p+2))
		var cant := _datos.decode_u16(p+4)
		_sectores[k] = Vector2i(p+6,cant)
		p += 6 + REGISTRO*cant
	assert(p == _datos.size())

func aplicar_patina(textura:Texture2D) -> void:
	_material.set_shader_parameter("revoque",textura)

func iluminar(noche: float,lluvia: float) -> void:
	_material.set_shader_parameter("noche",noche)
	_material.set_shader_parameter("lluvia",lluvia)

func agregar(nodo: StaticBody3D,k: Vector2i,_datos_calle: PackedByteArray,_cantidad: int) -> void:
	if not _sectores.has(k):
		return
	var rango: Vector2i = _sectores[k]
	var grupos := {}
	for i in rango.y:
		var p := rango.x+i*REGISTRO
		var x := _datos.decode_s16(p)*.01
		var z := _datos.decode_s16(p+2)*.01
		var giro := _datos.decode_s16(p+4)*.0001
		var y := _datos.decode_u16(p+6)*.01
		var ancho := _datos.decode_u16(p+8)*.001
		var alto := _datos.decode_u16(p+10)*.001
		var modelos := _datos.decode_u32(p+12)
		var luz := _datos[p+16]/255.0
		var base := Basis(Vector3.UP,giro).scaled_local(Vector3(ancho,alto,1.0))
		while modelos != 0:
			var id := (modelos & 15)-1
			modelos >>= 4
			if not grupos.has(id):
				grupos[id] = []
			var cg: Array = grupos[id]
			cg.append(Transform3D(base,Vector3(x,y,z)))
			cg.append(Color(luz,luz,luz,1))
			y += alto*ALTURA
	# Una llamada de dibujo por diseño y por sector de 64 m, sin nodos por objeto.
	for id in grupos:
		var g: Array = grupos[id]
		var lote := MultiMesh.new()
		lote.transform_format = MultiMesh.TRANSFORM_3D
		lote.use_colors = true
		lote.mesh = _modelos[id]
		lote.instance_count = g.size() >> 1
		for i in lote.instance_count:
			lote.set_instance_transform(i,g[2*i])
			lote.set_instance_color(i,g[2*i+1])
		var vista := MultiMeshInstance3D.new()
		vista.name = "Balcones_%d" % id
		vista.multimesh = lote
		vista.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vista.visibility_range_end = 104.0
		vista.visibility_range_end_margin = 6.0
		nodo.add_child(vista)

# En el pasaje las prendas ya están en exterior.res y tienen el desnivel del
# terreno aplicado. Sustituir sólo sus triángulos. Se conservan sogas, pinzas,
# barandas y todos los materiales de la escena original.
func centro(juego) -> void:
	var pasaje: Node3D = juego.get_node("Pasaje")
	if pasaje.has_node("RopaAlViento"):
		return
	var fachada: MeshInstance3D = pasaje.get_node("Edificios")
	var origen := fachada.mesh as ArrayMesh
	if origen == null or origen.get_surface_count()<2:
		return
	var mat := origen.surface_get_material(1) as ShaderMaterial
	var atlas: Texture2D = mat.get_shader_parameter("atlas")
	if atlas.get_size()!=Vector2(4092,4096):
		return
	var a := origen.surface_get_arrays(1)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var ropa := SurfaceTool.new()
	ropa.begin(Mesh.PRIMITIVE_TRIANGLES)
	# En esta misma superficie hay 39 adoquines sueltos. Sus caras superiores
	# deben compartir iluminación y humedad con el piso sin aplanar el bisel.
	var piedras := PackedInt32Array()
	var partes := 0
	var j := 0
	while j < v.size():
		# Rectángulo de los seis paños de la v32, con margen de medio texel.
		var punto := uv[j]*atlas.get_size()
		if punto.x>=3432.0 and punto.x<3816.0 and punto.y>=2652.0 and punto.y<2844.0:
			var recorte := (uv[j+2]-uv[j])*atlas.get_size()
			if recorte.distance_to(Vector2(123.662,59.67))<0.16:
				var fila := (j>>2)*6
				for t in range(fila,fila+6):
					piedras.append(indices[t])
					indices[t] = j
		if absf(punto.y-3738.5)<.1 and punto.x>=402.5 and punto.x<1169.5:
			var tam := (uv[j+2]-uv[j])*atlas.get_size()
			var caras := 3 if absf(tam.x-41.844)<.1 else 1
			if absf(tam.y-191.0)<.1 and (caras==3 or absf(tam.x-127.066)<.1) and j+4*caras<=v.size():
				var clave := floori((punto.x-402.5)*6.0/767.0)
				var fin := j+4*(caras-1)
				_prenda(ropa,partes*65,clave,v[j],v[fin+1],v[fin+2],v[j+3])
				partes += 1
				var desde := (j>>2)*6
				# Recorrer hacia adelante sin recalcular los índices siguientes.
				for t in range(desde,desde+6*caras):
					indices[t] = j
				j += 4*caras
				continue
		j += 4
	if partes == 0:
		return
	var copia := origen.duplicate() as ArrayMesh
	copia.surface_remove(1)
	a[Mesh.ARRAY_INDEX] = indices
	copia.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	copia.surface_set_material(copia.get_surface_count()-1,mat)
	fachada.mesh = copia
	if not piedras.is_empty():
		var granito := MeshInstance3D.new()
		granito.name = "GranitoSuelto"
		var esm := ArrayMesh.new()
		var pa := []
		pa.resize(Mesh.ARRAY_MAX)
		var cimas := PackedVector3Array()
		var orden := PackedInt32Array()
		var remap := {}
		for indice in piedras:
			if not remap.has(indice):
				remap[indice] = cimas.size()
				cimas.append(v[indice])
			orden.append(remap[indice])
		pa[Mesh.ARRAY_INDEX] = orden
		pa[Mesh.ARRAY_VERTEX] = cimas
		esm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,pa)
		granito.mesh = esm
		granito.material_override = pasaje.get_node("Veredas").material_override
		granito.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		granito.transform = fachada.transform
		pasaje.add_child(granito)
	var tela := MeshInstance3D.new()
	tela.name = "RopaAlViento"
	tela.mesh = ropa.commit()
	tela.material_override = _material
	tela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tela.transform = fachada.transform
	pasaje.add_child(tela)

func _prenda(tela: SurfaceTool,inicio: int,id: int,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	# La fila superior está anclada. Los pliegues aumentan hacia el dobladillo.
	var normal := (b-a).cross(Vector3.UP).normalized()
	for fila in 5:
		var caida := fila*.25
		for columna in 13:
			var u := columna/12.0
			var p := a.lerp(b,u).lerp(d.lerp(c,u),caida)
			var pliegue := sin(u*PI*7.0+caida*.51)
			p += normal*caida*(.036*pliegue+.023*sin(PI*caida))
			p.y += caida*caida*.013*sin(u*PI*4.0)
			tela.set_uv(Vector2(8.5+(id+u)*1535./6.,8.5+caida*383.)/2048.)
			tela.set_uv2(Vector2(caida,0))
			var luz := .84+.13*pliegue
			tela.set_color(Color(luz,luz,luz))
			tela.add_vertex(p)
			if fila>0 and columna>0:
				var q := inicio+fila*13+columna
				for k in [q-14,q-13,q,q-14,q,q-1]:
					tela.add_index(k)
