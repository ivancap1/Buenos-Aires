extends RefCounted
## Cinco puertas y dos anchos de zaguán. Se conservan la malla y el material
## de cada variante al descargar una cuadra. La numeración cambia por portal.
const DIR := "res://datos/portales/"
const PASO := 14
var _material := ShaderMaterial.new()
var _modelos: Array[ArrayMesh] = []
var _situacion := PackedByteArray()
var _sectores := {}

func preparar(_ciudad, _plano: Image) -> void:
	_material.shader = load("res://scripts/portal.gdshader")
	_material.set_shader_parameter("atlas",load(DIR+"portales.webp"))
	var f := FileAccess.open(DIR+"frentes.bin",FileAccess.READ)
	if not f:
		push_error("No se encontraron las puertas porteñas")
		return
	while f.get_position()<f.get_length():
		var n := f.get_32()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(n*12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = f.get_buffer(n*8).to_vector2_array()
		a[Mesh.ARRAY_TEX_UV2] = f.get_buffer(n*8).to_vector2_array()
		a[Mesh.ARRAY_COLOR] = f.get_buffer(n*16).to_color_array()
		var indices := PackedInt32Array()
		for i in range(0,n,4):
			indices.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))
		a[Mesh.ARRAY_INDEX] = indices
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		m.surface_set_material(0,_material)
		_modelos.append(m)
	f.close()
	assert(_modelos.size()==10)
	_situacion = FileAccess.get_file_as_bytes(DIR+"situacion.bin")
	var p := 0
	while p < _situacion.size():
		var k := Vector2i(_situacion.decode_s16(p),_situacion.decode_s16(p+2))
		var n := _situacion.decode_u16(p+4)
		_sectores[k] = Vector2i(p+6,n)
		p += 6+n*PASO
	assert(p==_situacion.size())

func iluminar(noche: float,lluvia: float) -> void:
	_material.set_shader_parameter("noche",noche)
	_material.set_shader_parameter("lluvia",lluvia)

func _placa(numero: int) -> Color:
	var texto := str(numero)
	var cifras := Color.WHITE
	var inicio := (4-texto.length())>>1
	for i in texto.length():
		cifras[i+inicio] = float(texto.unicode_at(i)-48)*.1
	return cifras

func agregar(nodo: StaticBody3D,k: Vector2i,_datos: PackedByteArray,_cantidad: int) -> void:
	if not _sectores.has(k):
		return
	var rango: Vector2i = _sectores[k]
	var lotes := {}
	for i in rango.y:
		var p := rango.x+i*PASO
		var pos := Vector3(_situacion.decode_s16(p)*.01,0.,_situacion.decode_s16(p+2)*.01)
		var giro := _situacion.decode_s16(p+4)*.0001
		var escala := Vector3(_situacion.decode_u16(p+6)*.001,_situacion.decode_u16(p+8)*.001,1.)
		var numero := _situacion.decode_u16(p+10)
		var modelo := _situacion[p+12]
		var luz := _situacion[p+13]/255.0
		if not lotes.has(modelo):
			lotes[modelo] = []
		var base := Basis(Vector3.UP,giro).scaled_local(escala)
		lotes[modelo].append([Transform3D(base,pos),_placa(numero),Color(luz,luz,luz,1.)])
	for modelo in lotes:
		var grupo: Array = lotes[modelo]
		var lote := MultiMesh.new()
		lote.mesh = _modelos[modelo]
		lote.transform_format = MultiMesh.TRANSFORM_3D
		lote.use_custom_data = true
		lote.use_colors = true
		lote.instance_count = grupo.size()
		for j in grupo.size():
			lote.set_instance_transform(j,grupo[j][0])
			lote.set_instance_custom_data(j,grupo[j][1])
			lote.set_instance_color(j,grupo[j][2])
		var vista := MultiMeshInstance3D.new()
		vista.name = "Portales_%d" % modelo
		vista.multimesh = lote
		vista.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vista.visibility_range_end = 102.0
		vista.visibility_range_end_margin = 6.0
		nodo.add_child(vista)
