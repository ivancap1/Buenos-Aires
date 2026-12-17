extends RefCounted
## Las chapas, perfiles y pliegues de cada frente comparten una sola malla.
const DIR := "res://datos/baldios/"
const LADO := 64
var _sectores := {}
var _material := ShaderMaterial.new()

func preparar(_ciudad, _plano: Image) -> void:
	_material.shader = load("res://scripts/baldio.gdshader")
	_material.set_shader_parameter("atlas",load(DIR+"chapas.webp"))
	var f := FileAccess.open(DIR+"cercos.bin",FileAccess.READ)
	if not f:
		push_error("No se pudo abrir el archivo de cercos")
		return
	_sectores.clear()
	while f.get_position() < f.get_length():
		var x := f.get_float()
		var z := f.get_float()
		var n := f.get_32()
		if n==0 or n%4!=0 or f.get_position()+n*44>f.get_length():
			push_error("Datos de baldío incompletos")
			f.close()
			return
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = f.get_buffer(n*12).to_vector3_array()
		arrays[Mesh.ARRAY_TEX_UV] = f.get_buffer(n*8).to_vector2_array()
		arrays[Mesh.ARRAY_COLOR] = f.get_buffer(n*16).to_color_array()
		arrays[Mesh.ARRAY_TEX_UV2] = f.get_buffer(n*8).to_vector2_array()
		var indices := PackedInt32Array()
		for i in range(0,n,4):
			indices.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))
		arrays[Mesh.ARRAY_INDEX]=indices
		var cerco := ArrayMesh.new()
		cerco.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		cerco.surface_set_material(0,_material)
		var k := Vector2i(floori(x/LADO),floori(z/LADO))
		if not _sectores.has(k):
			_sectores[k] = []
		_sectores[k].append([Vector3(x-k.x*LADO,0,z-k.y*LADO),cerco])
	f.close()

func iluminar(noche: float,lluvia: float) -> void:
	_material.set_shader_parameter("noche",noche)
	_material.set_shader_parameter("lluvia",lluvia)

func agregar(nodo: StaticBody3D,k: Vector2i,_datos: PackedByteArray,_cantidad: int) -> void:
	if not _sectores.has(k):
		return
	for solar in _sectores[k]:
		var cartel := MeshInstance3D.new()
		cartel.name = "CercoDeChapa"
		cartel.position = solar[0]
		cartel.mesh = solar[1]
		cartel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.add_child(cartel)
