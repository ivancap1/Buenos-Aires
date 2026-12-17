extends Control
const Partida := preload("res://scripts/partida.gd")
const VISTAS := ["noche","tarde","dia","reflejos"]
const DESTINO := "res://bollini.tscn"
var a: TextureRect
var b: TextureRect
var titulo: TextureRect
var caja := VBoxContainer.new()
var botones: Array[Button] = []
var pie := Label.new()
var aviso := Label.new()
var oscurecer := ColorRect.new()
var reloj := 0.0
var turno := 0
var confirmando := false
var espera := false
var guardado: Dictionary
var importada: Dictionary = {}
var quieto := false

static func estilo(color: String, borde: String) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(color)
	s.border_color = Color(borde)
	s.set_border_width_all(1)
	s.set_corner_radius_all(5)
	s.set_content_margin_all(10.0)
	return s

static func boton(texto: String, accion: Callable) -> Button:
	var btn := Button.new()
	btn.text = texto
	btn.custom_minimum_size = Vector2(314,52)
	btn.add_theme_font_size_override("font_size",19)
	btn.add_theme_color_override("font_color",Color("f5ddaa"))
	btn.add_theme_color_override("font_hover_color",Color("fff6dc"))
	btn.add_theme_color_override("font_focus_color",Color("fff6dc"))
	btn.add_theme_color_override("font_disabled_color",Color("ac9c83"))
	btn.add_theme_stylebox_override("normal",estilo("111b1ce8","967746"))
	btn.add_theme_stylebox_override("pressed",estilo("4e2118","e2aa48"))
	btn.add_theme_stylebox_override("hover",estilo("752e1aec","f1c678"))
	btn.add_theme_stylebox_override("focus",estilo("822e17cf","ecc36e"))
	btn.add_theme_stylebox_override("disabled",estilo("141819aa","66513b"))
	btn.pressed.connect(accion)
	return btn

func _imagen() -> TextureRect:
	var img := TextureRect.new()
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(img)
	return img

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	guardado = Partida.leer()
	get_window().files_dropped.connect(_soltar)
	a = _imagen()
	b = _imagen()
	a.texture = _foto(0)
	b.texture = _foto(1)
	b.modulate.a = 0.0
	var pano := TextureRect.new()
	add_child(pano)
	pano.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var velo := GradientTexture2D.new()
	velo.gradient = Gradient.new()
	velo.gradient.colors = PackedColorArray([Color("0b0c11e3"),Color("0b0a101c")])
	velo.fill_to = Vector2(0.88,0)
	pano.texture = velo
	titulo = _imagen()
	titulo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	titulo.texture = load("res://datos/portada/vivir-su-vida.webp")
	add_child(caja)
	caja.add_theme_constant_override("separation",12)
	botones.append(boton("Nueva partida",_nueva))
	botones.append(boton("Cargar partida",_cargar))
	for btn in botones: caja.add_child(btn)
	botones[1].disabled = guardado.is_empty()
	for t in [aviso,pie]:
		add_child(t)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.add_theme_color_override("font_color",Color("f1ddb7"))
		t.add_theme_color_override("font_shadow_color",Color.BLACK)
		t.add_theme_constant_override("shadow_offset_y",2)
	pie.text = "© Todos los derechos reservados    ·    El aguantadero S.A."
	pie.add_theme_font_size_override("font_size",14)
	add_child(oscurecer)
	oscurecer.color = Color("0c1216")
	oscurecer.modulate.a = 0.0
	oscurecer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	oscurecer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	move_child(aviso,-1)
	_restablecer()
	resized.connect(_acomodar)
	_acomodar()

func _acomodar() -> void:
	var centro := size.x * (0.31 if size.x/size.y>1.35 else 0.5)
	var ancho := minf(size.y*0.9,size.x*0.71)
	titulo.size = Vector2(ancho,ancho/2)
	titulo.position = Vector2(centro-ancho/2,size.y*0.33-ancho/4)
	caja.position = Vector2(centro-157.0,size.y*0.603)
	caja.size = Vector2(314,116)
	aviso.size.x = 620
	aviso.position = Vector2(centro-310,size.y*0.603+135)
	pie.position = Vector2(0,size.y-42)
	pie.size.x = size.x
	_panear()

func _foto(i: int) -> Texture2D:
	return load("res://datos/portada/menu-"+VISTAS[i%VISTAS.size()]+".webp")

func _panear() -> void:
	var t := reloj/10.0
	a.size = size*1.16
	b.size = size*1.16
	var x := t if turno%2==0 else 1.0-t
	a.position = Vector2(-size.x*0.16*x,-size.y*(0.07+t*0.04))
	b.position = Vector2(-size.x*0.16*(1-turno%2),-size.y*0.07)
	b.modulate.a = smoothstep(8.5,10.0,reloj)

func _process(delta: float) -> void:
	if espera:
		var status := ResourceLoader.load_threaded_get_status(DESTINO)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var escena := ResourceLoader.load_threaded_get(DESTINO) as PackedScene
			espera = false
			get_tree().change_scene_to_packed(escena)
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			espera = false
			oscurecer.modulate.a = 0.0
			_restablecer()
			aviso.text = "No se pudo abrir el barrio. Revisá la importación."
		return
	if quieto: return
	reloj += delta
	if reloj >= 10.0:
		reloj = 0.0
		turno += 1
		a.texture = b.texture
		b.texture = _foto(turno+1)
	_panear()

func _restablecer() -> void:
	confirmando = false
	importada = {}
	botones[0].text = "Nueva partida"
	botones[1].text = "Cargar partida"
	botones[0].disabled = false
	botones[1].disabled = guardado.is_empty()
	botones[0 if guardado.is_empty() else 1].grab_focus()
	aviso.text = "" if guardado.is_empty() else "Última partida    ·    "+str(guardado.get("fecha","")).left(16)

func _nueva() -> void:
	if not importada.is_empty():
		_entrar(importada)
	elif guardado.is_empty() or confirmando:
		_entrar({})
	else:
		confirmando = true
		aviso.text = "Se reemplazará el progreso de esta computadora."
		botones[0].text = "Empezar de cero"
		botones[1].text = "Cancelar"
		botones[1].grab_focus()

func _cargar() -> void:
	if confirmando: _restablecer()
	elif not guardado.is_empty(): _entrar(guardado)

func _entrar(estado: Dictionary) -> void:
	if espera: return
	espera = true
	get_tree().set_meta("partida_bollini",estado)
	for btn in botones: btn.disabled = true
	oscurecer.modulate.a = 0.88
	aviso.text = "Cargando el Pasaje Bollini…"
	aviso.position = size/2-Vector2(310,16)
	ResourceLoader.load_threaded_request(DESTINO)

func _unhandled_input(e: InputEvent) -> void:
	if espera: return
	if e.is_action_pressed("ui_cancel") and confirmando: _restablecer()
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_P:
		quieto = not quieto

func _soltar(rutas: PackedStringArray) -> void:
	if espera: return
	_restablecer()
	if rutas.size()!=1 or rutas[0].get_extension().to_lower()!="json":
		aviso.text = "Elegí solo un archivo de partida .json"
		return
	var f := FileAccess.open(rutas[0],FileAccess.READ)
	if not f or f.get_length() > 16384:
		aviso.text = "No se pudo leer esa partida."
		return
	importada = Partida.desde_web(f.get_as_text())
	f.close()
	if importada.is_empty():
		aviso.text = "Partida incompatible. El progreso local sigue intacto."
		return
	confirmando = true
	botones[0].text = "Importar partida web"
	botones[1].text = "Cancelar"
	botones[1].disabled = false
	botones[1].grab_focus()
	aviso.text = "Al confirmar, la partida de la web reemplazará el progreso local."
	if not importada.aviso.is_empty(): aviso.text += "\n"+importada.aviso
