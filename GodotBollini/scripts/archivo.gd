extends CanvasLayer
## El selector usa los mismos planos y giros que el tablón del zaguán.
const Catalogo = preload("res://datos/archivo/catalogo.gd")
const RAIZ := "res://datos/archivo/"
const FOTOS := ["foto-piano", "foto-mostrador", "foto-lionel", "foto-patio"]
const DIARIOS := ["El Eco del Pasaje", "Buenos Aires de noche", "El Diario del Barrio", "La Voz Porteña", "Guía del tango", "La Gaceta"]
const TINTA := Color("332620")
const AZUL := Color("233955")
const ROJO := Color("862f26")
const CREMA := Color("f3e2bb")
var abierto := false
var _juego
var _album := false
var _dorso := false
var _foto := 0
var _nota := 0
var _libro: VBoxContainer
var _lector: ScrollContainer
var _botones: HBoxContainer
var _fondo: ColorRect
var _tipografia: SystemFont
var _manuscrita: SystemFont
var _laminas := {}

func preparar(juego) -> void:
	_juego = juego
	layer = 12
	hide()
	_tipografia = SystemFont.new()
	_tipografia.font_names = PackedStringArray(["Georgia", "Times New Roman", "DejaVu Serif"])
	_manuscrita = _tipografia.duplicate()
	_manuscrita.font_italic = true
	_fondo = ColorRect.new()
	_fondo.color = Color(0.035,0.024,0.017,0.83)
	add_child(_fondo)
	_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new()
	_fondo.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mesa := VBoxContainer.new()
	mesa.add_theme_constant_override("separation",11)
	centro.add_child(mesa)
	var papel := PanelContainer.new()
	papel.add_theme_stylebox_override("panel",_caja(CREMA,Color("a88e60"),24,17))
	mesa.add_child(papel)
	_lector = ScrollContainer.new()
	_lector.custom_minimum_size = Vector2(868,506)
	_lector.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	papel.add_child(_lector)
	_libro = _columna(_lector)
	_botones = HBoxContainer.new()
	_botones.add_theme_constant_override("separation",10)
	mesa.add_child(_botones)

func _objetivo() -> Array:
	if not _juego.dentro or abierto or not _juego.libre():
		return []
	var pos: Vector3 = _juego.ojos.global_position
	if pos.x < -0.53 or pos.x > 0.5 or pos.z < -3.92 or pos.z > -0.18:
		return []
	var frente: Vector3 = -_juego.ojos.global_basis.z
	var rumbo := Vector2(frente.x,frente.z).normalized()
	if absf(rumbo.x)<0.19:
		return []
	var mejor := INF
	var elegido := []
	for o in Catalogo.POSICIONES:
		var t: float = (o[0]-pos.x)/rumbo.x
		if t<=0 or t>1.84 or t>=mejor:
			continue
		var u: float = o[3]*(pos.z+t*rumbo.y+o[2])
		var v: float = pos.y+tan(_juego.ojos.rotation.x)*t-o[1]
		var local := Vector2(u,v).rotated(-float(o[6]))
		var margen := 0.032 if o[8] and o[7]==0 else 0.005
		if absf(local.x)<o[4]*0.5+margen and absf(local.y)<o[5]*0.5+margen:
			elegido = o
			mejor = t
	if elegido.is_empty():
		var hito: Array = Catalogo.POSICIONES[-1]
		var delta := Vector2(hito[0]-pos.x,-hito[2]-pos.z)
		if rumbo.x < -0.22 and delta.length() < 1.81 and delta.normalized().dot(rumbo)>0.935 and absf(_juego.ojos.rotation.x)<0.34:
			elegido = hito
	return elegido

func aviso() -> String:
	var o := _objetivo()
	if o.is_empty():
		return ""
	return "Leer el recorte con E" if o[8] else "Ampliar la foto con E"

func interactuar() -> void:
	var o := _objetivo()
	if o.is_empty():
		return
	_album = not o[8]
	_dorso = false
	if _album:
		_foto = maxi(0,Catalogo.SECUENCIA.find(o[7]))
	else:
		_nota = o[7]
	abierto = true
	_juego.bloquear(true)
	_mostrar()
	show()

func cerrar() -> void:
	if not abierto:
		return
	abierto = false
	hide()
	_juego.bloquear(false)

func _input(event: InputEvent) -> void:
	if not abierto or not (event is InputEventKey and event.pressed):
		return
	get_viewport().set_input_as_handled()
	if event.echo and event.keycode not in [KEY_UP,KEY_DOWN]:
		return
	match event.keycode:
		KEY_E,KEY_ESCAPE: cerrar()
		KEY_LEFT: _pasar(-1)
		KEY_RIGHT: _pasar(1)
		KEY_TAB: _alternar()
		KEY_UP: _lector.scroll_vertical -= 52
		KEY_DOWN: _lector.scroll_vertical += 52
		KEY_PAGEUP: _lector.scroll_vertical -= 400
		KEY_PAGEDOWN: _lector.scroll_vertical += 400
		KEY_HOME: _lector.scroll_vertical = 0
		KEY_END: _lector.scroll_vertical = 5000

func _alternar() -> void:
	_album = not _album
	_nota = 0
	_dorso = false
	_mostrar()

func _pasar(salto: int) -> void:
	if _album:
		_foto = posmod(_foto+salto,Catalogo.SECUENCIA.size())
	elif _nota == 0:
		_dorso = not _dorso
	else:
		_nota = 0
	_mostrar()

func _mostrar() -> void:
	for grupo in [_libro,_botones]:
		for hijo in grupo.get_children():
			grupo.remove_child(hijo)
			hijo.queue_free()
	_lector.scroll_vertical = 0
	if _album:
		var id: int = Catalogo.SECUENCIA[_foto]
		_rotulo(_libro,"LA DAMA DE BOLLINI       /       ÁLBUM DEL ZAGUÁN",14,ROJO)
		_linea(_libro)
		_imagen(_libro,id,382)
		_rotulo(_libro,Catalogo.FOTOS[id],24,TINTA,true)
		_rotulo(_libro,"Fotografía de referencia" if id in [12,13,14,15] else "Recreación de ficción",14,ROJO)
		_boton("‹   Anterior",_pasar.bind(-1))
		_rotulo(_botones,"%02d / %02d" % [_foto+1,Catalogo.SECUENCIA.size()],17,CREMA)
		_boton("Siguiente   ›",_pasar.bind(1))
	elif _dorso:
		_reverso()
		_boton("Volver a la nota",_pasar.bind(1),true)
	else:
		_anverso()
		_boton("Dar vuelta el recorte" if _nota==0 else "La dama de vestido blanco",_pasar.bind(1),true)
	var hueco := Control.new()
	hueco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_botones.add_child(hueco)
	_boton("Leer la crónica" if _album else "Ver el álbum",_alternar)
	_boton("Cerrar   ·   Esc",cerrar)

func _anverso() -> void:
	var titulo: Array = Catalogo.TITULOS[_nota]
	var nota: Array = Catalogo.NOTAS[_nota]
	var cabecera := HBoxContainer.new()
	_libro.add_child(cabecera)
	_rotulo(cabecera,"BUENOS AIRES",13,ROJO)
	var nombre := _rotulo(cabecera,DIARIOS[_nota],32,TINTA,true)
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rotulo(cabecera,"N.º %d     •     RECOLETA" % (39+_nota),13,ROJO)
	_linea(_libro)
	_rotulo(_libro,str(titulo[2]).to_upper(),14,ROJO)
	_rotulo(_libro,titulo[0]+" "+titulo[1],36,TINTA)
	_linea(_libro)
	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation",18)
	_libro.add_child(cuerpo)
	var izq := _columna(cuerpo)
	var raya := ColorRect.new()
	raya.custom_minimum_size.x = 1
	raya.color = Color("b79a72")
	cuerpo.add_child(raya)
	var der := _columna(cuerpo)
	_imagen(izq,titulo[3],174 if _nota==0 else 235)
	_rotulo(izq,"Pasaje Bollini, a unos pasos del Rivadavia." if _nota==0 else "La noche de La Dama de Bollini",14,TINTA,true)
	for i in nota.size():
		var columna := izq if i<2 and _nota==0 else der
		var p := _rotulo(columna,nota[i],18,TINTA,i==nota.size()-1,true)
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_linea(_libro)
	_rotulo(_libro,"Crónica de ficción    ◆    Inspirada en el texto de Jorge Luis Borges sobre el pasaje" if _nota==0 else "Crónica de ficción    ◆    Archivo de La Dama de Bollini",14,ROJO)

func _reverso() -> void:
	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_top",55)
	margen.add_theme_constant_override("margin_left",108)
	margen.add_theme_constant_override("margin_right",109)
	_libro.add_child(margen)
	var columna := _columna(margen)
	columna.add_theme_constant_override("separation",15)
	for txt in ["Lionel,", "no tires la lata.", "Si el que está leyendo esto pregunta por mí, decile que se mire el puño izquierdo.", "Al de la derecha todavía no llegué."]:
		var l := _rotulo(columna,txt,28,AZUL,true,true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var firma := _rotulo(columna,"La de siempre",30,AZUL,true)
	firma.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var nacar := Control.new()
	nacar.custom_minimum_size = Vector2(70,83)
	columna.add_child(nacar)
	nacar.draw.connect(_boton_nacar.bind(nacar))

func _boton_nacar(n: Control) -> void:
	var c := Vector2(45,39)
	n.draw_circle(c+Vector2(3,5),29,Color("9d8767"),true,-1,true)
	n.draw_circle(c,30,Color("fcf5d9"),true,-1,true)
	n.draw_arc(c,24,0,TAU,44,Color("c4b99e"),2,true)
	for i in 4:
		var v := Vector2.RIGHT.rotated(0.3+i*PI*0.5)*10
		n.draw_circle(c+v,3,Color("3e3229"),true,-1,true)
		if i<2:
			n.draw_line(c-v,c+v,Color("352b28"),2,true)

func _imagen(c: Control,id: int,alto: int) -> void:
	var archivo: String = "album-bollini" if id<12 else ("sobremesas" if id>=16 else FOTOS[id-12])
	if not _laminas.has(archivo):
		_laminas[archivo] = load(RAIZ+archivo+".webp")
	var material: Texture2D = _laminas[archivo]
	if id<12 or id>=16:
		var recorte := AtlasTexture.new()
		recorte.atlas = material
		recorte.region = Rect2(6+(id%3)*512,5+floori(id/3.0)*256,500,246) if id<12 else Rect2(4+(id%4)*384,4+floori((id-16)/4.0)*256,376,248)
		recorte.filter_clip = true
		material = recorte
	var copia := TextureRect.new()
	copia.texture = material
	copia.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	copia.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	copia.custom_minimum_size.y = alto
	c.add_child(copia)

func _columna(c: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation",8)
	c.add_child(v)
	return v

func _linea(c: Control) -> void:
	var linea := ColorRect.new()
	linea.color = TINTA
	linea.custom_minimum_size.y = 2
	c.add_child(linea)

func _rotulo(c: Control,txt: String,talla: int,tinta: Color,italica:=false,ajustar:=false) -> Label:
	var lab := Label.new()
	lab.text = txt
	lab.add_theme_color_override("font_color",tinta)
	lab.add_theme_font_override("font",_manuscrita if italica else _tipografia)
	lab.add_theme_font_size_override("font_size",talla)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if ajustar:
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.add_theme_constant_override("line_spacing",2)
	c.add_child(lab)
	return lab

func _caja(fondo: Color,borde: Color,pad_x: int,pad_y: int) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fondo
	estilo.border_color = borde
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(3)
	estilo.content_margin_left = pad_x
	estilo.content_margin_right = pad_x
	estilo.content_margin_top = pad_y
	estilo.content_margin_bottom = pad_y
	return estilo

func _boton(t: String,accion: Callable,acento:=false) -> void:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_color_override("font_color",TINTA if acento else CREMA)
	b.add_theme_color_override("font_hover_color",CREMA)
	b.add_theme_font_size_override("font_size",16)
	b.add_theme_stylebox_override("normal",_caja(Color("edca86") if acento else Color("251c18"),Color("bd995e"),18,11))
	b.add_theme_stylebox_override("hover",_caja(Color("77422e"),Color("e5be87"),18,11))
	b.pressed.connect(accion)
	_botones.add_child(b)
