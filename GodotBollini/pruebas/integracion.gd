extends SceneTree
## Carga menú y dos veces el mundo. No escribe partidas reales.
const Partida := preload("res://scripts/partida.gd")
var juego

func _initialize() -> void:
	prueba.call_deferred()

func tecla(codigo: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = codigo
	ev.pressed = true
	juego._unhandled_input(ev)

func ciclo(n: int) -> void:
	for _i in n:
		await physics_frame

func dialogo(acciones: Array) -> void:
	for paso in acciones:
		match paso:
			0: juego._interactuar()
			-1: juego.charlas._avanzar()
			8: juego.charlas._marcar(4)
			_: juego.charlas._elegir(paso-1)

func prueba() -> void:
	assert(DisplayServer.get_name()=="headless")
	var menu = load("res://inicio.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	await ciclo(2)
	menu._entrar({})
	await scene_changed
	juego = current_scene
	await ciclo(15)
	assert(juego.listo and juego.libre())
	tecla(KEY_P)
	assert(juego.en_pausa)
	tecla(KEY_P)
	tecla(KEY_M)
	await ciclo(22)
	assert(juego.telefono.abierto and juego.jugador.usando_celu)
	juego.telefono._pulsar("mapa")
	juego.telefono.seguir("Kiosco 24 h")
	assert(juego.telefono.ruta.size()>1)
	tecla(KEY_M)
	tecla(KEY_M)
	juego.telefono._pulsar("mapa")
	juego.telefono._pulsar("buscar")
	juego.telefono.consulta="Peña 2650"
	juego.telefono._buscar()
	assert(not juego.telefono.resultados.is_empty())
	juego.telefono._seleccionar(0)
	juego.telefono._pulsar("viaje")
	await ciclo(16)
	assert(juego.urbano and juego.jugador.is_on_floor() and not juego.telefono.abierto)
	tecla(KEY_R)
	await ciclo(4)
	tecla(KEY_L)
	assert(juego.ambiente.modo=="lluvia")
	tecla(KEY_T)
	tecla(KEY_Y)
	tecla(KEY_6)
	await ciclo(20)
	assert(juego._indicio()=="Interactuar con E")
	dialogo([0])
	await ciclo(2)
	assert(juego.vendedor._activo and juego.modal)
	dialogo([-1,1,-1,-1,1,-1,1])
	await ciclo(2)
	assert(juego.charlas.caja.puchos==10 and not juego.modal and juego.ojos.current)
	tecla(KEY_F)
	assert(juego.charlas.caja.pitadas==1)
	print("OK · inicio, pausa, mapa, ruta, clima, kiosco y compra")
	tecla(KEY_9)
	await ciclo(3)
	assert(juego.archivo.aviso()=="Leer el recorte con E")
	juego._interactuar()
	assert(juego.archivo.abierto)
	juego.archivo.cerrar()
	tecla(KEY_5)
	await ciclo(4)
	dialogo([0])
	assert(juego.lionel._dialogo and juego.charlas.modo=="lionel")
	dialogo([-1,1,-1,-1,-1,1,-1,8,1,-1,-1,1])
	assert(juego.charlas.caja.plata==(25000 if juego.charlas.resultado==4 else 10000))
	assert(not juego.modal and not juego.lionel._dialogo)
	dialogo([0,-1,2,-1,-1,1])
	assert(juego.charlas.caja.trabajo=="barrer")
	assert(juego.pianista.activo)
	print("OK · lectura, conversación, apuesta, misión, actuación")
	tecla(KEY_7)
	await ciclo(28)
	assert(juego.urbano and juego.jugador.is_on_floor())
	assert(juego.ciudad._cargados.size() <= 25 and juego.ciudad._cargados.size()>0)
	assert(juego.ciudad.kioscos.size() == 942)
	var p = juego.jugador.position
	juego._prueba()
	for n in 5:
		juego.comienzo=Time.get_ticks_usec()-4100000
		juego.ultimo=Time.get_ticks_usec()-18000
		juego._medir()
	assert(juego.urbano and juego.jugador.position.distance_to(p)<0.5)
	tecla(KEY_R)
	await ciclo(5)
	assert(not juego.urbano and juego.jugador.collision_mask==1)
	juego.jugador.position = Vector3(56,0,0)
	juego.antes_del_corte = 0
	juego._cambiar_sector(0.05)
	await ciclo(4)
	assert(juego.urbano)
	juego.jugador.position = Vector3(19,0,-17)
	juego.antes_del_corte = 0
	juego._cambiar_sector(0.05)
	await ciclo(10)
	assert(not juego.urbano and juego.jugador.is_on_floor())
	print("OK · zonas exteriores, 942 referencias, ida y vuelta por el borde")
	tecla(KEY_5)
	await ciclo(3)
	var guardado: Dictionary = {"pos":[1.04,0,-5.25,1.334,-0.122],"dentro":true,"urbano":false,"piano":juego.pianista.guardar(),"cuenta":juego.charlas.guardar(),"mapa":juego.telefono.guardar(),"reloj":juego.ambiente.guardar()}
	tecla(KEY_P)
	juego._volver_menu()
	await scene_changed
	await ciclo(4)
	current_scene._entrar(JSON.parse_string(JSON.stringify(guardado)))
	await scene_changed
	juego = current_scene
	await ciclo(5)
	assert(juego.dentro and juego.charlas.caja.puchos==10 and juego.charlas.caja.trabajo=="barrer")
	assert(juego.ambiente.modo=="lluvia")
	print("OK · ida al menú y recuperación de partida")
	juego.queue_free()
	await ciclo(18)
	quit()
