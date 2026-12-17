extends RefCounted

# Las ubicaciones se sortean una sola vez en puente/veredas.py, con el
# catastro y la lista de árboles ya resueltos. Un sector sólo consulta su
# intervalo y comparte las 28 mallas con todos los demás.
const DIR := "res://datos/veredas/"
const LADO := 3328
var _pisos: ShaderMaterial
var _material := ShaderMaterial.new()
var _mallas: Array[ArrayMesh] = []
var _lugares := PackedByteArray()
var _sectores := {}

func preparar(ciudad, _plano: Image) -> void:
	_pisos = ciudad._pisos
	var campo := FileAccess.get_file_as_bytes(DIR+"cordones.bin").decompress(LADO*LADO*2,FileAccess.COMPRESSION_DEFLATE)
	if campo.size() != LADO*LADO*2:
		push_error("No se pudo leer el trazado de cordones.")
		return
	var mapa := Image.create_from_data(LADO,LADO,false,Image.FORMAT_RG8,campo)
	var textura_cordones := ImageTexture.create_from_image(mapa)
	_pisos.set_shader_parameter("cordones",textura_cordones)
	ciudad._fachada.set_shader_parameter("cordones",textura_cordones)
	_pisos.set_shader_parameter("asfalto",load(DIR+"calle.webp"))
	for nombre in ["baldosa","sendero","pasto"]:
		_pisos.set_shader_parameter(nombre,load(DIR+nombre+".webp"))
	_material.shader = load("res://scripts/vereda_relieve.gdshader")
	_material.set_shader_parameter("piezas",load(DIR+"relieves.webp"))
	_material.set_shader_parameter("baldosa",load(DIR+"baldosa.webp"))
	_leer_mallas()
	_lugares = FileAccess.get_file_as_bytes(DIR+"lugares.bin")
	_sectores.clear()
	var i := 0
	while i < _lugares.size():
		var k := Vector2i(_lugares.decode_s16(i),_lugares.decode_s16(i+2))
		var n := _lugares.decode_u16(i+4)
		_sectores[k] = Vector2i(i+6,n)
		i += 6+n*7

func _leer_mallas() -> void:
	_mallas.clear()
	var datos := FileAccess.get_file_as_bytes(DIR+"relieves.bin").to_float32_array()
	var t := 0
	while t < datos.size():
		var caras := int(datos[t])
		t += 1
		var xyz := PackedVector3Array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var tonos := PackedColorArray()
		var indices := PackedInt32Array()
		for i in caras:
			for j in 4:
				xyz.append(Vector3(datos[t],datos[t+1],datos[t+2]))
				var modo := int(datos[t+5])
				if modo == 2:
					var rg := int(datos[t+3])
					tonos.append(Color8(rg&255,rg>>8,int(datos[t+4])))
					uv.append(Vector2.ZERO)
				else:
					tonos.append(Color.WHITE)
					uv.append(Vector2(datos[t+3],datos[t+4]))
				uv2.append(Vector2(modo,0.54 if _mallas.size()>=20 else 0.13))
				t += 6
			var a := 4*i
			indices.append_array(PackedInt32Array([a,a+1,a+2]))
			if xyz[a+2] != xyz[a+3]:
				indices.append_array(PackedInt32Array([a,a+2,a+3]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = xyz
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		arrays[Mesh.ARRAY_COLOR] = tonos
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,_material)
		_mallas.append(mesh)

func agregar(nodo: StaticBody3D, k: Vector2i, _datos: PackedByteArray, _cantidad: int) -> void:
	if not _sectores.has(k):
		return
	var registro: Vector2i = _sectores[k]
	var t := registro.x
	for i in registro.y:
		var id := _lugares[t+6]
		var m := MeshInstance3D.new()
		m.mesh = _mallas[id]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 58.0 if id<8 else 29.0
		m.visibility_range_end_margin = 3.0
		m.position = Vector3(_lugares.decode_s16(t)*0.01,0,_lugares.decode_s16(t+2)*0.01)
		m.rotation.y = -_lugares.decode_s16(t+4)*0.0001
		nodo.add_child(m)
		t += 7

func iluminar(noche: float, lluvia: float) -> void:
	_pisos.set_shader_parameter("noche",noche)
	_pisos.set_shader_parameter("lluvia",lluvia)
	_material.set_shader_parameter("noche",noche)
	_material.set_shader_parameter("lluvia",lluvia)
