extends SceneTree
## godot --headless --path GodotBollini --script ../puente/pesos.gd -- /ruta/intermedio/lionel.raw
func _initialize() -> void:
	var datos := FileAccess.get_file_as_bytes(OS.get_cmdline_user_args()[0]).to_float32_array()
	assert(datos.size() > 0 and datos.size()%44==0)
	var busqueda := {}
	for k in range(0,datos.size(),44):
		var v := Vector3(datos[k],datos[k+1],datos[k+2])
		if not busqueda.has(v):
			busqueda[v]=[]
		busqueda[v].append(k)
	var malla: ArrayMesh = load("res://modelos/interior.res")
	var archivo := FileAccess.open_compressed("res://datos/lionel/postura.bin",FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
	archivo.store_32(malla.get_surface_count())
	var total := 0
	for i in malla.get_surface_count():
		var origen: PackedVector3Array = malla.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		var info := PackedFloat32Array()
		for j in range(0,origen.size(),4):
			if not busqueda.has(origen[j]):
				continue
			var candidatos: Array = busqueda[origen[j]]
			for k: int in candidatos:
				var coincide := true
				for q in range(1,4):
					var t := k+q*11
					if origen[j+q] != Vector3(datos[t],datos[t+1],datos[t+2]):
						coincide=false
						break
				if not coincide:
					continue
				info.append(j)
				for q in range(4):
					var t := k+q*11+3
					info.append_array(datos.slice(t,t+8))
				candidatos.erase(k)
				total+=1
				break
		archivo.store_32(origen.size())
		archivo.store_32(info.size())
		archivo.store_buffer(info.to_byte_array())
		print("Atlas ", i, " · ", info.size()/33," caras")
	archivo.close()
	print("Vinculadas ",total," de ",datos.size()/44," caras")
	if total*44 != datos.size():
		push_error("Volvé a generar interior.res desde la misma versión")
		quit(1)
		return
	quit()
