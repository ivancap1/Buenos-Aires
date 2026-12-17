extends SceneTree
# Recibe las caras y texturas generadas desde el juego web. Ejecutar una sola vez al regenerar.
func _initialize() -> void:
	var raíz := OS.get_cmdline_user_args()[0]
	for zona in ["exterior", "interior"]:
		var archivo := FileAccess.open(raíz.path_join(zona + ".geo"), FileAccess.READ)
		assert(archivo)
		var malla := ArrayMesh.new()
		var total := 0
		for i in archivo.get_32():
			var n := archivo.get_32()
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = archivo.get_buffer(n * 12).to_vector3_array()
			arrays[Mesh.ARRAY_TEX_UV] = archivo.get_buffer(n * 8).to_vector2_array()
			arrays[Mesh.ARRAY_TEX_UV2] = archivo.get_buffer(n * 8).to_vector2_array()
			arrays[Mesh.ARRAY_COLOR] = archivo.get_buffer(n * 16).to_color_array()
			var indices := PackedInt32Array()
			indices.resize(n * 3 / 2)
			var k := 0
			for j in range(0, n, 4):
				indices[k] = j
				indices[k+1] = j+1
				indices[k+2] = j+2
				indices[k+3] = j
				indices[k+4] = j+2
				indices[k+5] = j+3
				k += 6
			arrays[Mesh.ARRAY_INDEX] = indices
			malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			assert(malla.get_surface_count() == i+1)
			malla.surface_set_material(i, material(zona + str(i)))
			total += n / 4
		assert(archivo.get_position() == archivo.get_length())
		print(zona, " · ", total, " caras · ", malla.get_surface_count(), " lotes")
		guardar(malla, zona)
	terreno()
	quit()

func material(nombre: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/pintura.gdshader")
	var textura := load("res://datos/" + nombre + ".webp") as Texture2D
	assert(textura and textura.get_width() > 0)
	mat.set_shader_parameter("atlas", textura)
	mat.set_shader_parameter("salon", nombre.begins_with("interior"))
	mat.set_shader_parameter("piso", nombre == "suelo")
	return mat

func guardar(malla: ArrayMesh, nombre: String) -> void:
	var err := ResourceSaver.save(malla, "res://modelos/" + nombre + ".res", ResourceSaver.FLAG_COMPRESS)
	assert(err == OK)

func terreno() -> void:
	var alto := FileAccess.get_file_as_bytes("res://datos/suelo.bin").to_float32_array()
	assert(alto.size() == 577*577)
	var eje := PackedInt32Array()
	for v in 577:
		var d := absi(v - 288)
		if d <= 92 or (d <= 180 and v % 2 == 0) or v % 4 == 0:
			eje.push_back(v)
	var lado := eje.size()
	var vertices := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for j in lado:
		var z := eje[j]
		for i in lado:
			var x := eje[i]
			var y := alto[z*577+x]
			vertices.push_back(Vector3(x*0.25-72,y-0.004,z*0.25-72))
			uv.push_back(Vector2(x/576.0,z/576.0))
			if i+1 < lado and j+1 < lado:
				var k := j*lado+i
				indices.append_array(PackedInt32Array([k,k+1,k+lado+1,k,k+lado+1,k+lado]))
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = vertices
	datos[Mesh.ARRAY_TEX_UV] = uv
	datos[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,datos)
	malla.surface_set_material(0,material("suelo"))
	guardar(malla,"suelo")
	print("Piso · ", vertices.size(), " puntos")
