extends RefCounted
## Cubiertas trianguladas por manzana y prototipos de las cuatro ochavas.
const DIR := "res://datos/ciudad/"
var _datos := PackedByteArray()
var _zonas := {}
var _techos := ShaderMaterial.new()
var _esquinas := preload("res://scripts/esquinas.gd").new()
var _patina: ImageTexture

func preparar(ciudad,_plano: Image) -> void:
	_esquinas.preparar(ciudad,_plano)
	var imagen := Image.create_from_data(1024,1024,false,Image.FORMAT_RGB8,FileAccess.get_file_as_bytes(DIR+"revoque.bin"))
	imagen.generate_mipmaps()
	_patina = ImageTexture.create_from_image(imagen)
	ciudad._fachada.set_shader_parameter("revoque",_patina)
	_techos.shader = load("res://scripts/cubierta.gdshader")
	_techos.set_shader_parameter("revoque",_patina)
	_datos = FileAccess.get_file_as_bytes(DIR+"cubiertas.bin")
	var i := 0
	while i < _datos.size():
		var k := Vector2i(_datos.decode_s16(i),_datos.decode_s16(i+2))
		_zonas[k] = i
		i += 14 + _datos.decode_u32(i+8) + _datos.decode_u16(i+12)*21
	assert(i == _datos.size())

func centro(juego) -> void:
	var edificio: MeshInstance3D = juego.get_node("Pasaje/Edificios")
	for n in edificio.mesh.get_surface_count():
		var m := edificio.mesh.surface_get_material(n) as ShaderMaterial
		if m: m.set_shader_parameter("revoque",_patina)
	for modulo in juego.ciudad._modulos:
		if modulo.has_method("aplicar_patina"):
			modulo.aplicar_patina(_patina)

func iluminar(noche:float,lluvia:float) -> void:
	_techos.set_shader_parameter("noche",noche)
	_techos.set_shader_parameter("lluvia",lluvia)
	_esquinas.iluminar(noche,lluvia)

func agregar(nodo:StaticBody3D,k:Vector2i,_filas:PackedByteArray,_n:int) -> void:
	if not _zonas.has(k):return
	var ini: int = _zonas[k]
	var n := _datos.decode_u32(ini+4)
	var fin := ini+14+_datos.decode_u32(ini+8)
	if n:
		var datos := _datos.slice(ini+14,fin).decompress(n*12,FileAccess.COMPRESSION_DEFLATE)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = datos.to_vector3_array()
		a[Mesh.ARRAY_INDEX] = PackedInt32Array(range(n))
		var tapa := ArrayMesh.new()
		tapa.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		tapa.surface_set_material(0,_techos)
		var techo := MeshInstance3D.new()
		techo.name = "Cubiertas"
		techo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		techo.mesh = tapa
		nodo.add_child(techo)
	for j in _datos.decode_u16(ini+12):
		var i := fin+j*21
		var v := _esquinas.crear(_datos[i+20])
		var ancho := _datos.decode_float(i+12)
		var altura := _datos.decode_float(i+16)
		v.transform = Transform3D(Basis(Vector3.UP,_datos.decode_float(i+8)).scaled_local(Vector3(ancho,altura,ancho)),Vector3(_datos.decode_float(i),0.,_datos.decode_float(i+4)))
		v.visibility_range_end = 138.
		nodo.add_child(v)
