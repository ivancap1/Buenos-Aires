extends RefCounted
## Cuatro esquinas de 12 m modulares. Los vértices y el material se comparten entre parcelas.
const DIR := "res://datos/esquinas/"
var _material := ShaderMaterial.new()
var _modelos: Array[ArrayMesh] = []

func preparar(_ciudad, _plano: Image) -> void:
	_material.shader = load("res://scripts/esquina.gdshader")
	_material.set_shader_parameter("atlas",load(DIR+"arquitectura.webp"))
	_modelos.clear()
	var f := FileAccess.open(DIR+"modelos.bin",FileAccess.READ)
	if not f:
		push_error("Faltan las esquinas del barrio")
		return
	for tipo in 4:
		var n := f.get_32()
		assert(n>0 and n%4==0)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(n*12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = f.get_buffer(n*8).to_vector2_array()
		a[Mesh.ARRAY_TEX_UV2] = f.get_buffer(n*8).to_vector2_array()
		a[Mesh.ARRAY_COLOR] = f.get_buffer(n*16).to_color_array()
		var indices := PackedInt32Array()
		for j in range(0,n,4):
			indices.append_array(PackedInt32Array([j,j+1,j+2,j,j+2,j+3]))
		a[Mesh.ARRAY_INDEX] = indices
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		m.surface_set_material(0,_material)
		_modelos.append(m)
	assert(f.get_position()==f.get_length())
	f.close()

func iluminar(noche: float,lluvia: float) -> void:
	_material.set_shader_parameter("noche",noche)
	_material.set_shader_parameter("lluvia",lluvia)

func crear(indice: int) -> Node3D:
	var cuerpo := MeshInstance3D.new()
	cuerpo.name = ["LaEquitativa","FrenteCeleste","MiradorCurvo","CasaDelReloj"][indice]
	cuerpo.mesh = _modelos[indice]
	cuerpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cuerpo
