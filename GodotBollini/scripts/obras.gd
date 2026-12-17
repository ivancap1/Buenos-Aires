extends RefCounted
## Las catorce obras comparten la misma geometría, orientada al eje de cada calle.
## Conservamos la colisión de las vallas que trae la manzana.
const DIR := "res://datos/obras/"
const LADO := 64.0
var _material := ShaderMaterial.new()
var _equipo := ArrayMesh.new()
var _sectores := {}

func preparar(_ciudad, _plano: Image) -> void:
	_material.shader = load("res://scripts/obra_vial.gdshader")
	_material.set_shader_parameter("atlas",load(DIR+"vial.webp"))
	var f := FileAccess.open(DIR+"equipo.bin",FileAccess.READ)
	# Por vértice, xyz + uv + dos indicadores de material + color RGBA.
	if not f or not f.get_length() or f.get_length()%176!=0:
		push_error("Falta el modelo de la obra vial o está incompleto.")
		return
	var n := int(f.get_length()/44)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var xyz := f.get_buffer(12*n).to_vector3_array()
	a[Mesh.ARRAY_VERTEX] = xyz
	a[Mesh.ARRAY_TEX_UV] = f.get_buffer(8*n).to_vector2_array()
	a[Mesh.ARRAY_TEX_UV2] = f.get_buffer(8*n).to_vector2_array()
	a[Mesh.ARRAY_COLOR] = f.get_buffer(16*n).to_color_array()
	f.close()
	var indices := PackedInt32Array()
	for i in range(0,n,4):
		indices.append_array(PackedInt32Array([i,i+1,i+2]))
		if xyz[i+2]!=xyz[i+3]:
			indices.append_array(PackedInt32Array([i,i+2,i+3]))
	a[Mesh.ARRAY_INDEX] = indices
	_equipo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	_equipo.surface_set_material(0,_material)
	var cortes: Array = JSON.parse_string(FileAccess.get_file_as_string(DIR+"cortes.json"))
	for corte in cortes:
		var p := Vector2(corte[2],corte[3])
		var k := Vector2i((p/LADO).floor())
		if not _sectores.has(k):
			_sectores[k] = []
		var eje := Vector3(corte[4],0,corte[5]).normalized()
		var base := Basis(eje,Vector3.UP,eje.cross(Vector3.UP))
		var local := p - Vector2(k)*LADO
		_sectores[k].append([int(corte[0]),Transform3D(base,Vector3(local.x,0,local.y))])

func iluminar(noche: float,lluvia: float) -> void:
	_material.set_shader_parameter("noche",noche)
	_material.set_shader_parameter("lluvia",lluvia)

func agregar(nodo: StaticBody3D,k: Vector2i,_datos: PackedByteArray,_cantidad: int) -> void:
	if not _sectores.has(k):
		return
	for obra in _sectores[k]:
		var vista := MeshInstance3D.new()
		vista.mesh = _equipo
		vista.name = "ObraVial_%d" % obra[0]
		vista.transform = obra[1]
		vista.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vista.visibility_range_end = 132.0
		vista.visibility_range_end_margin = 4.0
		nodo.add_child(vista)
