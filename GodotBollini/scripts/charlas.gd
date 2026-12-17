extends Node
## La transacción se resuelve una sola vez antes de la animación.
const Trabajo = preload("res://scripts/trabajos.gd")
const LIO := "Lionel Bollini"
const KIOSCO := "Andrés    ·    Kiosquero"
const PAGOS := {"barrer":6000,"lavar":9000}
const INICIAL := {"plata":30000,"trabajo":null,"barrido":0,"lavados":0,"fundacion":false,"servido":false,"puchos":0,"pitadas":0}
const ORO := Color("e9b669")
const PAPEL := Color("fff2d6")
const CERRAR := ["Hasta luego","cerrar"]
const TOMAR := ["Tomar el fernet","tomar"]
const VASO := ["Dejalo en la barra","cerrar"]
const LABURO := ["¿Tenés algún laburo?","laburo"]
const PEDIR := ["Quiero un fernet","pedir"]
const PAQUETE := ["¿Me das un paquete de diez?","paquete"]
const UBICACION := ["¿Dónde queda La Dama?","ubicacion"]
var juego
var caja: Dictionary = INICIAL.duplicate()
var oficio := Trabajo.new()
var capa: CanvasLayer
var ventana: PanelContainer
var nombre: Label
var saldo: Label
var linea: Label
var leyenda: Label
var encargo: Label
var cartel: Label
var inventario: Label
var numeros: HBoxContainer
var respuestas: Array[Button] = []
var voz := AudioStreamPlayer.new()
var camara: Camera3D
var opciones: Array = []
var modo := ""
var sigue := ""
var espera := 0.0
var elegido := 0
var resultado := 0
var monton := -1
var reloj := 0.0
var duracion := 0.0
var arrastre := false
var giro := 0.0
var inclinacion := 0.0
var mensaje := ""

func preparar(padre) -> void:
	juego = padre
	capa = CanvasLayer.new()
	capa.layer = 8
	add_child(capa)
	capa.add_child(oficio)
	oficio.preparar(juego)
	oficio.actualizar(caja)
	voz.volume_db = -5.0
	add_child(voz)
	_interfaz()
	camara = Camera3D.new()
	camara.near = .04
	camara.fov = 54.0
	juego.add_child(camara)
	camara.current = false

func guardar() -> Dictionary:
	return caja.duplicate()

func restaurar(datos: Dictionary) -> void:
	if modo != "":
		_cerrar()
	caja = INICIAL.duplicate()
	for k in ["plata","puchos","pitadas","barrido","lavados"]:
		if typeof(datos.get(k)) in [TYPE_FLOAT,TYPE_INT]:
			caja[k] = clampi(int(datos[k]),0,999999999)
	for k in ["fundacion","servido"]:
		if datos.get(k) is bool:
			caja[k] = datos[k]
	if datos.get("trabajo") in ["barrer","lavar"]:
		caja.trabajo = datos.trabajo
	caja.lavados = mini(3,caja.lavados) if caja.trabajo=="lavar" else 0
	caja.barrido = int(caja.barrido)&7 if caja.trabajo=="barrer" else 0
	caja.pitadas = mini(3,caja.pitadas) if caja.puchos else 0
	oficio.humo = 0
	oficio.queue_redraw()
	oficio.actualizar(caja)
	duracion = 0

func _pesos(n: int) -> String:
	var t := str(n)
	var i := t.length()-3
	while i>0:
		t = t.insert(i,".")
		i -= 3
	return "$"+t

func progreso() -> int:
	var b := int(caja.barrido)
	return int(caja.lavados)+(b&1)+((b>>1)&1)+((b>>2)&1)

func _pos() -> Vector2:
	var v: Vector3 = juego.jugador.position
	return Vector2(v.x,v.z)

func _pista() -> String:
	var p := _pos()
	if juego.dentro:
		if caja.trabajo=="barrer" and oficio.cerca(p,juego.jugador)>=0:
			return "barrer"
		if caja.trabajo=="lavar" and progreso()<3 and p.y< -16.52 and p.distance_to(Vector2(-.3,-19.25))<2.48:
			return "lavar"
		if p.x>=.09 and p.x<=1.91 and p.y<=-4.10 and p.y>=-7.46 and p.distance_to(Vector2(-.995,-5.727))<2.83:
			return "lionel"
	else:
		for punto in juego.puntos_kiosco:
			if p.distance_squared_to(punto)<6.76:
				return "kiosco"
	return ""

func aviso() -> String:
	if modo!="" or not juego.libre():
		return ""
	match _pista():
		"barrer": return "Barrer con E"
		"lavar": return "Lavar la vajilla con E"
		"lionel","kiosco": return "Interactuar con E"
	return ""

func interactuar() -> void:
	if modo!="" or not juego.libre():
		return
	var pista := _pista()
	if pista=="":
		return
	modo = pista
	duracion = 0
	mensaje = ""
	juego.bloquear(true)
	match pista:
		"barrer":
			monton = oficio.cerca(_pos(),juego.jugador)
			reloj = 0
			giro = juego.jugador.rotation.y
			inclinacion = juego.ojos.rotation.x
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		"lavar":
			arrastre = false
			oficio.lavar(caja.lavados)
		"lionel":
			camara.position = Vector3(.48,1.62,-5.49)
			camara.rotation = Vector3(-.175,1.355,0)
			camara.current = true
			_saludar()
		"kiosco":
			_decir(KIOSCO,"¡Épale, pana! ¿Qué vas a llevar?",PAQUETE,UBICACION,"",0)

func tecla(codigo: int) -> void:
	if codigo != KEY_F or modo!="" or not juego.libre() or oficio.humo>0:
		return
	if caja.puchos<1:
		juego.avisar("No te quedan puchos. Hay un kiosco en la esquina.")
		return
	var n := int(caja.pitadas)+1
	caja.pitadas = n%4
	if n==4:
		caja.puchos -= 1
	oficio.pitada(n)

func _cerrar() -> void:
	if modo=="":
		return
	voz.stop()
	if modo=="lionel" and juego.get("lionel"):
		juego.lionel.frase(0.0)
	ventana.hide()
	opciones.clear()
	espera = 0
	sigue = ""
	if modo=="barrer":
		juego.jugador.rotation.y = giro
		juego.ojos.rotation.x = inclinacion
		oficio.escoba.hide()
		oficio.actualizar(caja)
	if modo=="lavar":
		oficio.lavar(-1)
	if modo=="lionel":
		oficio.actualizar(caja)
		juego.ojos.current = true
	modo = ""
	juego.bloquear(false)
	if not mensaje.is_empty():
		cartel.text = mensaje
		duracion = 3.6
		mensaje = ""

func _estilo(fondo: Color,borde: Color,ancho: int=1) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = fondo
	e.set_border_width_all(ancho)
	e.border_color = borde
	e.set_corner_radius_all(5)
	e.content_margin_left = 14
	e.content_margin_right = 14
	e.content_margin_top = 9
	e.content_margin_bottom = 9
	return e

func _texto(padre: Node,talla: int,color: Color) -> Label:
	var l := Label.new()
	padre.add_child(l)
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",talla)
	return l

func _boton(padre: Node,t: String,accion: Callable) -> Button:
	var b := Button.new()
	padre.add_child(b)
	b.text = t
	b.custom_minimum_size = Vector2(49,43)
	b.add_theme_font_size_override("font_size",16)
	b.add_theme_color_override("font_color",PAPEL)
	b.add_theme_color_override("font_hover_color",ORO)
	b.add_theme_stylebox_override("normal",_estilo(Color("253432"),Color("645841")))
	b.add_theme_stylebox_override("hover",_estilo(Color("28413b"),ORO))
	b.add_theme_stylebox_override("pressed",_estilo(Color("6f3821"),ORO))
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(accion)
	return b

func _interfaz() -> void:
	ventana = PanelContainer.new()
	capa.add_child(ventana)
	var piel := _estilo(Color("0e1919f7"),Color("ac8051"),2)
	piel.content_margin_left = 25
	piel.content_margin_right = 25
	piel.content_margin_top = 19
	piel.content_margin_bottom = 20
	ventana.add_theme_stylebox_override("panel",piel)
	ventana.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	ventana.offset_left = -414
	ventana.offset_right = 414
	ventana.offset_top = -48
	ventana.offset_bottom = -48
	ventana.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var filas := VBoxContainer.new()
	filas.add_theme_constant_override("separation",10)
	ventana.add_child(filas)
	var encabezado := HBoxContainer.new()
	filas.add_child(encabezado)
	nombre = _texto(encabezado,22,ORO)
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	saldo = _texto(encabezado,18,PAPEL)
	_boton(encabezado,"Esc   ×",_cerrar)
	linea = _texto(filas,22,PAPEL)
	linea.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	linea.custom_minimum_size = Vector2(774,63)
	linea.mouse_filter = Control.MOUSE_FILTER_STOP
	linea.gui_input.connect(_clic_texto)
	numeros = HBoxContainer.new()
	numeros.alignment = BoxContainer.ALIGNMENT_CENTER
	filas.add_child(numeros)
	for i in range(1,7):
		_boton(numeros,str(i),_marcar.bind(i))
	leyenda = _texto(filas,16,Color("bcaa8a"))
	var opciones_ui := HBoxContainer.new()
	opciones_ui.add_theme_constant_override("separation",12)
	filas.add_child(opciones_ui)
	for i in 2:
		var b := _boton(opciones_ui,"",_elegir.bind(i))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		respuestas.append(b)
	ventana.hide()
	encargo = _texto(capa,16,PAPEL)
	encargo.position = Vector2(22,118)
	inventario = _texto(capa,16,PAPEL)
	inventario.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	inventario.offset_top = 24
	inventario.offset_right = -24
	inventario.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	cartel = _texto(capa,23,ORO)
	cartel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cartel.set_anchors_preset(Control.PRESET_CENTER)
	cartel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cartel.grow_vertical = Control.GROW_DIRECTION_BOTH
	for c in [encargo,inventario,cartel]:
		c.add_theme_stylebox_override("normal",_estilo(Color("0e1919ef"),Color("ac8051")))
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.hide()

func _clic_texto(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed and espera>0:
		_avanzar()

func _decir(quien: String,t: String,a: Array=[],b: Array=[],proxima: String="",rumor: int=-1) -> void:
	ventana.show()
	nombre.text = quien
	saldo.text = _pesos(caja.plata)+"     "
	linea.text = t
	leyenda.text = "E para adelantar"
	numeros.hide()
	opciones = [a,b] if not a.is_empty() else []
	sigue = proxima
	for btn in respuestas:
		btn.disabled = true
		btn.text = "·"
	elegido = 0
	espera = clampf(t.length()*.017,0.65,1.44)
	if quien==LIO and juego.get("lionel"):
		juego.lionel.frase(espera)
	if rumor>=0 and DisplayServer.get_name() != "headless":
		var ruta := "res://datos/oficio/rumor%d.wav" % rumor
		if ResourceLoader.exists(ruta):
			voz.stream = load(ruta)
			voz.play()
			espera = voz.stream.get_length()
	_ajustar.call_deferred()

func _ajustar() -> void:
	ventana.size = Vector2(828,0)
	ventana.offset_bottom = -48
	ventana.offset_top = -48-ventana.get_combined_minimum_size().y

func _avanzar() -> void:
	espera = 0
	voz.stop()
	if modo=="lionel" and juego.get("lionel"):
		juego.lionel.frase(0.0)
	if sigue!="":
		var destino := sigue
		sigue = ""
		_resolver(destino)
		return
	if opciones.size()!=2:
		return
	leyenda.text = "1 o 2 para responder"
	for i in 2:
		respuestas[i].disabled = false
		respuestas[i].text = str(i+1)+"    "+opciones[i][0]

func _elegir(i: int) -> void:
	if espera>0 or opciones.size()!=2 or respuestas[i].disabled:
		return
	var accion: String = opciones[i][1]
	opciones.clear()
	_resolver(accion)

func _saludar() -> void:
	if caja.trabajo!=null:
		if progreso()==3:
			var monto := _pesos(PAGOS[caja.trabajo])
			var frase := "¡Se ve el piso! Ya lo había dado por perdido. ¿Venís por los "+monto+"?" if caja.trabajo=="barrer" else "Me dejaste las copas tan limpias que las voy a tener que contar. Te debo "+monto+"."
			_decir(LIO,frase,["Cobrar "+monto,"cobrar"],["Paso a cobrar después","cerrar"])
		else:
			var frase := "La mugre no se va a ir por vergüenza. Barriste %d de 3 rincones." if caja.trabajo=="barrer" else "Yo te espero. Los platos también. Llevás %d de 3 piezas."
			_decir(LIO,frase%progreso(),["Sigo con el trabajo","cerrar"],["Quiero dejarlo","renuncia"])
	elif caja.servido:
		_decir(LIO,"Ahí tenés tu fernet. Si se te derrite el hielo, te cobro el agua.",TOMAR,LABURO)
	else:
		_decir(LIO,"¿Qué te sirvo? Si venís a pedir fiado, avisame así no gasto tinta.",PEDIR,LABURO)

func _marcar(n: int) -> void:
	if not numeros.visible or espera>0:
		return
	elegido = n
	respuestas[0].text = "E    Tirar el dado · "+str(n)
	respuestas[0].disabled = false
	for i in 6:
		numeros.get_child(i).disabled = n==i+1

func _servir(n: int) -> void:
	if caja.servido or caja.plata<15000:
		_saludar()
		return
	resultado = randi_range(1,6) if n>0 else 0
	caja.servido = true
	if resultado==0 or resultado!=n:
		caja.plata -= 15000
	numeros.hide()
	if n==0:
		oficio.actualizar(caja)
		_decir(LIO,"Quince justitos. El hielo va de regalo porque te conozco.",TOMAR,VASO)
	else:
		elegido = n
		sigue = "resultado"
		nombre.text = "La apuesta"
		for b in respuestas:
			b.disabled = true
		leyenda.text = "Tirando el dado…"
		linea.text = "Elegiste el "+str(elegido)+"."
		espera = 1.15

func _resolver(accion: String) -> void:
	match accion:
		"cerrar": _cerrar()
		"tomar":
			caja.servido = false
			oficio.actualizar(caja)
			_cerrar()
		"pedir": _decir("Vos","Quiero un fernet.",[],[],"precio")
		"precio":
			_decir(LIO,"Para vos 15 mil.",[],[],"pensar")
			espera = 1.56
		"pensar":
			var alcanza: bool = caja.plata>=15000
			_decir("Para adentro","Me está cobrando más caro que siempre…",["Jugármela al dado","apostar"] if alcanza else ["No me alcanza","falta"],["Pagar $15.000","pagar"] if alcanza else LABURO)
		"falta": _decir(LIO,"¡Y yo que te hice precio de amigo! Si querés juntar unos mangos, hay laburo.",LABURO,CERRAR)
		"apostar": _decir(LIO,"Elegí del uno al seis. Si acertás, invita la casa. Si no, me pagás $15.000.",[],[],"selector")
		"selector":
			numeros.show()
			for b in numeros.get_children():
				b.disabled = false
			opciones = [["Tirar el dado","dado"],["Volver","pensar"]]
			leyenda.text = "Elegí del 1 al 6 y apretá E para tirar"
			respuestas[0].text = "Tirar el dado"
			respuestas[0].disabled = true
			respuestas[1].text = "←    Volver"
			respuestas[1].disabled = false
		"dado":
			if elegido>=1 and elegido<=6:
				_servir(elegido)
		"pagar": _servir(0)
		"resultado":
			var gano := resultado==elegido
			var apuesta := "Elegiste %d   ·   Salió %d   ·   " % [elegido,resultado]
			var frase := "¡La pucha! Va por mi cuenta. Anotá la fecha, que esto no se repite." if gano else "Y bueno… la suerte es loca. La caja es mía."
			oficio.actualizar(caja)
			_decir(LIO,apuesta+("Fernet gratis" if gano else "Pagaste $15.000")+"\n"+frase,TOMAR,VASO)
		"laburo": _decir("Vos","¿Tenés algún laburo?",[],[],"trabajos")
		"trabajos":
			_decir(LIO,"La última vez que barrí, el peso valía un dólar. Son tres montones. Te doy $6.000 cuando termines.",["Barrer el bar · $6.000","barrer"],["¿Qué más hay?","vajilla"])
		"vajilla":
			_decir(LIO,"Un plato, un vaso y una copa en la cocina, pasando las heladeras. $9.000. Si rompés algo, te quedás a vivir acá.",["Lavar la vajilla · $9.000","lavar"],["¿Y tu mamá?" if caja.fundacion else "¿Algo fuera del bar?","fundacion"])
		"fundacion":
			var regresar := ["Volver a los trabajos","trabajos"]
			if caja.fundacion:
				_decir(LIO,"Tengo anotado que me vas a dar una mano con mamá. Cuando abra la Fundación, te aviso.",regresar,CERRAR)
			else:
				_decir(LIO,"Mi vieja anda enferma. Cuando abra la Fundación, ¿la ayudarías a subir la escalera? Despacito, a su ritmo.",["Contá conmigo","prometer"],regresar)
		"prometer":
			caja.fundacion = true
			mensaje = "MISIÓN PENDIENTE\nAyudar a la mamá de Lionel cuando abra la Fundación"
			_decir(LIO,"Gracias, che. Esto sí que te lo debo. Te aviso cuando abra la Fundación.",["Volver a los trabajos","trabajos"],CERRAR)
		"barrer","lavar":
			if caja.trabajo==null:
				caja.trabajo = accion
				oficio.actualizar(caja)
				mensaje = "NUEVA MISIÓN\n"+("Barrer el bar   ·   Juntá los tres montículos." if accion=="barrer" else "Lavar la vajilla   ·   Buscá la bacha en la cocina.")
			_cerrar()
		"renuncia":
			_decir(LIO,"Si lo dejás a medias, perdés el avance y no te pago. ¿Estamos?",["Sí, lo dejo","abandonar"],["Mejor sigo","cerrar"])
		"abandonar","cobrar":
			var cobro := accion=="cobrar" and progreso()==3
			if cobro:
				caja.plata += PAGOS[caja.trabajo]
			caja.trabajo = null
			caja.barrido = 0
			caja.lavados = 0
			oficio.actualizar(caja)
			if cobro:
				_decir(LIO,"Contala tranquilo. Mirá que si sobra, es mía.",TOMAR if caja.servido else PEDIR,CERRAR)
			else:
				_saludar()
		"paquete": _decir("Vos","¿Me das un paquete de diez cigarros?",[],[],"precio_puchos")
		"precio_puchos":
			if caja.plata<5000:
				_decir(KIOSCO,"Son cinco mil, pana. Te faltan "+_pesos(5000-caja.plata)+". En La Dama a veces buscan una mano.",UBICACION,CERRAR,"",1)
			else:
				_decir(KIOSCO,"¡Claro, mi pana! La cajetilla de diez te sale en cinco mil pesos. ¿Te la llevas?",["Pagar $5.000","comprar"],["Mejor no, gracias","cerrar"],"",1)
		"comprar":
			if caja.plata>=5000:
				caja.plata -= 5000
				caja.puchos += 10
			_decir(KIOSCO,"Aquí tienes los diez, chamo. ¡Que te vaya bien!",["Guardar el paquete","cerrar"],UBICACION,"",2)
		"ubicacion": _decir("Vos","¿Dónde queda La Dama de Bollini?",[],[],"direccion")
		"direccion":
			var local := _pos().distance_to(Vector2(19.6277,-14.5495))<4
			_decir(KIOSCO,"Aquí mismito, pana. Sigue por esta acera hasta la puerta con los faroles. Ahí es." if local else "En el Pasaje Bollini, al 2281, pana. Ahí te atiende Lionel.",PAQUETE,CERRAR,"",3)

func _input(e: InputEvent) -> void:
	if modo=="":
		return
	if modo=="lavar":
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
			arrastre = e.pressed
			if arrastre:
				oficio.frotar(e.position)
		if e is InputEventMouseMotion and arrastre:
			oficio.frotar(e.position)
	if not (e is InputEventKey and e.pressed):
		return
	get_viewport().set_input_as_handled()
	if e.echo:
		return
	var k: int = e.keycode
	if k==KEY_ESCAPE:
		_cerrar()
		return
	var confirma := k in [KEY_E,KEY_ENTER,KEY_SPACE]
	if modo=="barrer":
		return
	if modo=="lavar":
		if confirma and not oficio.marcas.is_empty():
			oficio.frotar(oficio.size*.5+oficio.marcas[0])
		return
	if espera>0:
		if confirma:
			_avanzar()
		return
	if numeros.visible:
		if k>=KEY_1 and k<=KEY_6:
			_marcar(k-KEY_1+1)
		elif k==KEY_LEFT or k==KEY_BACKSPACE:
			_elegir(1)
		elif k==KEY_RIGHT:
			_marcar(elegido%6+1)
		elif confirma:
			_elegir(0)
	elif k in [KEY_1,KEY_2] or confirma:
		_elegir(1 if k==KEY_2 else 0)

func _process(dt: float) -> void:
	if juego==null:
		return
	var visible: bool = modo=="" and juego.libre() and not (juego.telefono and juego.telefono.abierto)
	oficio.visible = visible or modo=="lavar"
	encargo.visible = visible and juego.dentro and caja.trabajo!=null
	cartel.visible = visible and duracion>0
	duracion -= dt
	inventario.visible = visible and (caja.puchos>0 or oficio.humo>0)
	if inventario.visible:
		inventario.text = "%d puchos   ·   %d/4   ·   F" % [caja.puchos,oficio.cuenta if oficio.humo>0 else caja.pitadas]
	if encargo.visible:
		var p := progreso()
		encargo.text = ("Cobrá "+_pesos(PAGOS[caja.trabajo])+"   ·   Volvé con Lionel") if p==3 else (("Barrer" if caja.trabajo=="barrer" else "Lavar la vajilla")+"   ·   %d/3\n"%p+oficio.rumbo(_pos()))
	if modo=="barrer":
		reloj += dt
		var t := clampf(reloj/1.88,0,1)
		var d: Vector2 = oficio.SITIOS[monton]-_pos()
		var k := smoothstep(0,.16,t)*(1-smoothstep(.84,1,t))
		juego.jugador.rotation.y = lerp_angle(giro,atan2(-d.x,-d.y),k)
		juego.ojos.rotation.x = lerpf(inclinacion,-atan2(1.63,maxf(.52,d.length())),k)
		oficio.barrer(monton,t,_pos())
		if t>=1.0:
			caja.barrido = int(caja.barrido)|(1<<monton)
			_cerrar()
	elif modo=="lavar":
		if oficio.marcas.is_empty():
			caja.lavados += 1
			if progreso()==3:
				mensaje = "VAJILLA LISTA\nVolvé con Lionel para cobrar $9.000"
				_cerrar()
			else:
				oficio.lavar(caja.lavados)
	elif espera>0:
		espera -= dt
		if sigue=="resultado":
			linea.text = "Elegiste %d    ·    %d" % [elegido,1+int(espera*22)%6]
		if espera<=0:
			_avanzar()

