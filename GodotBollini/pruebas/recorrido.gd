extends SceneTree
# Prueba de integración sin tomar el control del mouse o del teclado.
func _initialize() -> void:
	comprobar.call_deferred()

func comprobar() -> void:
	var juego = load("res://bollini.tscn").instantiate()
	root.add_child(juego)
	var pj = juego.jugador
	var vistas: Dictionary = juego.calle.sitios
	var cuenta := 0
	for mesh in [juego.get_node("Pasaje/Edificios").mesh,juego.get_node("Pasaje/Veredas").mesh,juego.get_node("LaDama/Salon").mesh]:
		for i in mesh.get_surface_count():
			var m = mesh.surface_get_material(i)
			assert(m.shader != null)
			var textura = m.get_shader_parameter("atlas")
			assert(textura != null and textura.get_width() > 0)
			assert(mesh.surface_get_array_len(i)>0 and mesh.surface_get_array_index_len(i)>0)
			cuenta+=1
	print("Materiales con geometría y textura · ",cuenta)
	for pose in vistas.values()+[juego.calle.inicio,juego.calle.salida]:
		juego._ubicar(false,pose)
		for _i in 18:
			await physics_frame
		assert(pj.is_on_floor())
		assert(absf(pj.position.y-pose[1])<0.28)
	assert(juego._cerca())
	juego._puerta()
	assert(juego.dentro and juego.get_node("LaDama").visible)
	for item in juego.sala.vistas:
		juego._ubicar(true,item.pos)
		assert(pj._paso_libre(pj.position.x,pj.position.z))
		for _i in 8:
			await physics_frame
		assert(pj.is_on_floor() and absf(pj.position.y)<0.03)
	juego._ubicar(true,juego.sala.inicio)
	juego._puerta()
	assert(not juego.dentro)
	var posicion = pj.position
	juego._prueba()
	for i in 5:
		assert(juego.paso==i)
		juego.comienzo=Time.get_ticks_usec()-4100000
		juego.ultimo=Time.get_ticks_usec()-18000
		juego._medir()
	assert(juego.paso == -1 and pj.position == posicion)
	print("OK · ",vistas.size()," vistas exteriores, inicio y salida, ",juego.sala.vistas.size()," interiores, puerta y 5 tramos de prueba simulados")
	juego.queue_free()
	for _i in 12: await process_frame
	await create_timer(0.15).timeout
	quit()
