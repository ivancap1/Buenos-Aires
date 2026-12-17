extends SceneTree
## Ensayo de las manzanas completas, instancias y navegación en la 0.4.
var juego
var totales := {"Kiosco24h_":0,"CercoDeChapa":0,"ObraVial_":0,"Portales_":0,
	"LaEquitativa":0,"FrenteCeleste":0,"MiradorCurvo":0,"CasaDelReloj":0,
	"Cubiertas":0,"Semaforos":0}
var incidencias := 0
func _initialize() -> void:
	verificar.call_deferred()

func exigir(test:bool, contexto:String) -> void:
	if not test:
		incidencias += 1
		push_error(contexto)

func tecla(k:int) -> void:
	var ev:=InputEventKey.new()
	ev.keycode=k
	ev.pressed=true
	juego._unhandled_input(ev)

func verificar() -> void:
	if DisplayServer.get_name()!="headless":
		quit(2)
		return
	juego = load("res://bollini.tscn").instantiate()
	root.add_child(juego)
	current_scene=juego
	var barrio = juego.ciudad
	for k in barrio._mapa:
		barrio._agregar(k)
		var nodo:StaticBody3D=barrio._cargados[k]
		for item in nodo.get_children():
			if not item is GeometryInstance3D:continue
			for clave in totales:
				if item.name.begins_with(clave):
					if item is MultiMeshInstance3D:
						totales[clave]+=item.multimesh.instance_count
					else:
						totales[clave]+=1
						exigir(item.mesh!=null and item.mesh.get_surface_count()>0,str(item.name))
						if clave=="Kiosco24h_":
							exigir(item.mesh.surface_get_array_len(0)>15000,"Falta el interior de la vidriera")
							var p:=Vector2(item.global_position.x,item.global_position.z)
							var frente:=Vector2(-item.global_basis.x.x,-item.global_basis.x.z).normalized()
							var mira:bool=false
							for q in barrio.kioscos:
								if p.distance_squared_to(q)<6.76 and frente.dot((q-p).normalized())>.998:
									mira=true
									break
							exigir(mira,"Revisar el punto de compra de %s"%p)
		barrio._cargados.erase(k)
		nodo.free()
	print("Sectores ",barrio._mapa.size()," · ",totales)
	exigir(totales["Kiosco24h_"]==942 and totales["ObraVial_"]==14 and totales["CercoDeChapa"]==15,"Pérdida de locales, obras o solares")
	exigir(totales["Semaforos"]==1157 and totales["Portales_"]>=7000,"Semáforos o portales incompletos")
	for estilo in ["LaEquitativa","FrenteCeleste","MiradorCurvo","CasaDelReloj"]:
		exigir(totales[estilo]>=19,estilo)
	for j in juego.VISTAS_BARRIO.size():
		tecla(KEY_F2)
		for t in 6:await physics_frame
		await process_frame
		var toma:Array=juego.VISTAS_BARRIO[j]
		var objetivo:=Vector2(toma[0],toma[1])
		var p:=Vector2(juego.jugador.position.x,juego.jugador.position.z)
		exigir(juego.urbano and objetivo.distance_to(p)<1.5,"Cámara de prueba %d en %s, prevista %s"%[j,p,objetivo])
		if j==0:
			exigir(juego._indicio()=="Interactuar con E","Sin interacción en sucursal de Peña")
			juego._interactuar()
			for n in 3:await process_frame
			exigir(juego.vendedor._activo and juego.modal,"Vendedor de sucursal inactivo")
			for paso in [-1,1,-1,-1,1,-1,1]:
				if paso<0:juego.charlas._avanzar()
				else:juego.charlas._elegir(0)
			for n in 3:await process_frame
			exigir(juego.charlas.caja.puchos==10 and not juego.modal and juego.ojos.current,"Compra de sucursal fallida")
	tecla(KEY_R)
	exigir(not barrio.activo and not juego.urbano,"Regreso al sector central")
	print("Vistas urbanas probadas ",juego.VISTAS_BARRIO.size()," · incidencias ",incidencias)
	juego.queue_free()
	for i in 18:await physics_frame
	quit(1 if incidencias else 0)
