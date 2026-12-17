extends SceneTree
## Prueba de la entrega 0.4. No lee ni escribe la partida de usuario.
var juego

func _initialize() -> void:
	verificar.call_deferred()

func tecla(codigo: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = codigo
	ev.pressed = true
	juego._unhandled_input(ev)

func verificar() -> void:
	assert(DisplayServer.get_name()=="headless")
	juego = load("res://bollini.tscn").instantiate()
	root.add_child(juego)
	current_scene = juego
	var centro: Node3D = juego.get_node("Pasaje")
	var ciudad = juego.ciudad
	assert(ciudad._modulos.size()==9)
	assert(centro.get_node("RopaAlViento").mesh.surface_get_array_len(0)==46*65)
	assert(centro.get_node("GranitoSuelto").mesh.surface_get_array_len(0)==39*4)
	for objeto in ["HojarascaYBrotes","HalosFaroles","GranitoSuelto"]:
		assert(centro.get_node(objeto).mesh.surface_get_array_index_len(0)>0)
	var piso: ShaderMaterial = centro.get_node("Veredas").material_override
	for tex in ["baldosa","piedra","calle","pasto","sendero"]:
		var imagen: Texture2D = piso.get_shader_parameter(tex)
		assert(imagen.get_width()>=1024 and imagen.get_image().has_mipmaps())
	assert(piso.get_shader_parameter("planta").get_width()==576)
	assert(piso.get_shader_parameter("reflejos").get_width()==288)
	var ambiente = juego.ambiente
	ambiente.ritmo = 0.0
	ambiente.minutos = 720
	ambiente.lluvia = 0.0
	ambiente.modo = "seco"
	ambiente._fijar_luz(true)
	assert(piso.get_shader_parameter("noche")<0.02)
	ambiente.minutos = 30
	ambiente.modo = "lluvia"
	ambiente.lluvia = 1.0
	ambiente._fijar_luz(true)
	assert(piso.get_shader_parameter("lluvia")==1. and piso.get_shader_parameter("noche")==1.)
	print("OK · adoquines y veredas, materiales de día y de noche, 46 prendas y 39 piedras en relieve")
	tecla(KEY_M)
	var mano = juego.telefono.vista.mano
	for i in 115:
		mano.avanzar(juego.telefono,1./60.)
	assert(juego.jugador.usando_celu and not mano.gotas.is_empty())
	mano.secar()
	assert(mano.pasada==0.)
	for i in 95:
		mano.avanzar(juego.telefono,1./60.)
	assert(mano.pasada<0.)
	tecla(KEY_M)
	juego.charlas.caja.puchos = 10
	for n in 4:
		tecla(KEY_F)
		assert(juego.charlas.caja.pitadas==(n+1)%4)
		assert(juego.charlas.oficio.humo>0)
		juego.charlas.oficio._process(2.01)
	assert(juego.charlas.caja.puchos==9)
	print("OK · vidrio, lluvia, limpieza y cuatro pitadas por unidad")
	tecla(KEY_7)
	for i in 70:
		ciudad._process(0.016)
	var totales := {"Arbolado":0,"Semaforos":0,"Alumbrado":0,"Balcones_":0,"Portales_":0}
	for cuerpo in ciudad._cargados.values():
		for nodo in cuerpo.get_children():
			if nodo is MultiMeshInstance3D:
				for prefijo in totales:
					if nodo.name.begins_with(prefijo):
						totales[prefijo] += nodo.multimesh.instance_count
	for tipo in totales:
		assert(totales[tipo]>0)
	print("OK · Peña y Laprida y sectores vecinos ",totales)
	for pos in [Vector3(340,0,-40),Vector3(-712,0,-440),Vector3(1100,0,200),Vector3(454,0,610),Vector3(203,0,251.36)]:
		juego._ciudad(pos,0,0)
		for i in 80:
			ciudad._process(0.016)
		assert(ciudad._cargados.size()<=25 and not ciudad._cargados.is_empty())
		assert(ciudad._cola.is_empty() and ciudad._pendientes.is_empty())
		await process_frame
	tecla(KEY_R)
	assert(not ciudad.activo and centro.visible and juego.jugador.collision_mask==1)
	print("OK · renovación de cuadrantes y retorno al pasaje")
	juego.queue_free()
	for i in 22:
		await physics_frame
	quit()
