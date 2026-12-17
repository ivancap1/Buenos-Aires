extends Control
## Geometría transitoria del bar y animaciones en primera persona.
const SITIOS := [Vector2(1.24,-9.92),Vector2(4.66,-10.10),Vector2(5.02,-3.20)]
const LUGARES := ["Fondo de la barra","Entrada al patio","Frente al piano"]
const PIEZAS := ["Plato","Vaso","Copa"]
const MANCHAS := [Vector2(-46,-32),Vector2(32,14),Vector2(-20,59),Vector2(57,-54),Vector2(14,-85),Vector2(-69,15),Vector2(-19,-10)]
var raiz: Node3D
var montones: Array[Node3D] = []
var vaso: Node3D
var escoba: Node3D
var pieza := -1
var marcas: Array[Vector2] = []
var puntero := Vector2.ZERO
const Pitada := preload("res://scripts/pitada.gd")
var gesto := Pitada.new()
var humo := 0.0
var cuenta := 0
var libreta: Dictionary
var resaltado := -1

func preparar(juego) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	gesto.iniciar(juego)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz = Node3D.new()
	juego.get_node("LaDama").add_child(raiz)
	var azar := RandomNumberGenerator.new()
	azar.seed = 148
	for p in SITIOS:
		var m := Node3D.new()
		raiz.add_child(m)
		m.position = Vector3(p.x,0.012,p.y)
		m.visible = false
		montones.append(m)
		for i in 26:
			var a := azar.randf_range(0.0,TAU)
			var r := azar.randf_range(0.0,0.23)
			var c := Color(["936541","754a27","fcda82","be4f2c","e3d6ad","79754a"][i%6])
			var resto := _forma(m,Vector3(cos(a)*r,(0.29-r)*0.24,sin(a)*r),Vector3(0.09,0.038,0.065),c)
			resto.rotation = Vector3(sin(a),a,cos(a)*0.65)
	escoba = Node3D.new()
	raiz.add_child(escoba)
	escoba.hide()
	_forma(escoba,Vector3(0,0.069,0),Vector3(.42,.105,.07),Color("cc9a51"))
	_forma(escoba,Vector3(0,0.13,0),Vector3(.4,.05,.07),Color("842c19"))
	_forma(escoba,Vector3(0,0.87,0),Vector3(.035,1.46,.035),Color("8e512d"))
	vaso = Node3D.new()
	raiz.add_child(vaso)
	vaso.position = Vector3(-.165,1.12,-5.758)
	vaso.hide()
	for i in 4:
		var ancho := [0.074,0.074,0.076,0.08][i] as float
		var alto := [0.012,0.125,0.019,0.006][i] as float
		var y := [0.006,0.074,0.146,0.158][i] as float
		_forma(vaso,Vector3(0,y,0),Vector3(ancho,alto,ancho),Color(["b4c5c9","3b1c0e","dfbb84","f4e0be"][i]),true)
	_forma(vaso,Vector3(.019,.189,0),Vector3(.005,.104,.005),Color("d64a35")).rotation.z = -.23

func _forma(padre: Node3D,p: Vector3,s: Vector3,c: Color,redonda:=false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	if redonda:
		var tubo := CylinderMesh.new()
		tubo.height = s.y
		tubo.bottom_radius = s.x*.47
		tubo.top_radius = s.x*.5
		tubo.radial_segments = 16
		n.mesh = tubo
	else:
		var b := BoxMesh.new()
		b.size = s
		n.mesh = b
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = c
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = p
	padre.add_child(n)
	return n

func actualizar(caja: Dictionary) -> void:
	libreta = caja
	for i in 3:
		montones[i].visible = caja.trabajo=="barrer" and (int(caja.barrido)&(1<<i))==0
		montones[i].scale = Vector3.ONE
	vaso.visible = caja.servido

func cerca(pos: Vector2, jugador) -> int:
	for i in 3:
		if montones[i].visible and pos.distance_to(SITIOS[i]) < 1.45:
			var libre := true
			for j in range(1,10):
				var p := pos.lerp(SITIOS[i],j/10.0)
				if not jugador._paso_libre(p.x,p.y):
					libre = false
					break
			if libre:
				return i
	return -1

func rumbo(pos: Vector2) -> String:
	if libreta.trabajo == "lavar":
		if pos.y < -16.5 and pos.x < 2.24:
			return "Bacha de la cocina"
		if pos.y> -11.91 or pos.x>1.8:
			return "Al fondo, por las heladeras"
		return "Pasá entre las heladeras" if pos.x>-.80 else "Seguí hasta la cocina"
	var d := INF
	var sitio := ""
	for i in 3:
		var distancia := pos.distance_to(SITIOS[i])
		if montones[i].visible and distancia < d:
			d = distancia
			sitio = LUGARES[i] + "   ·   %.1f m" % d
	return sitio

func barrer(i: int,t: float,desde: Vector2) -> void:
	var p: Vector2 = SITIOS[i]
	var ang := (p-desde).angle()
	escoba.show()
	escoba.rotation = Vector3(-.31,-ang-PI/2,0)
	escoba.position = Vector3(p.x,0.0,p.y)+Vector3(-sin(ang),.0,cos(ang))*sin(t*TAU*2)*.29
	montones[i].scale = Vector3.ONE*maxf(.01,1-t*t)

func lavar(i: int) -> void:
	pieza = i
	marcas.clear()
	if i>=0:
		for p in MANCHAS:
			marcas.push_back(p if i==0 else p*Vector2(.67,.72)+Vector2(0,-37 if i==2 else 0))
		puntero = Vector2(158,54)
	queue_redraw()

func frotar(pos: Vector2) -> void:
	if pieza < 0:
		return
	puntero = pos-size*.5
	for i in range(marcas.size()-1,-1,-1):
		if puntero.distance_to(marcas[i]) < 34:
			marcas.remove_at(i)
	queue_redraw()

func _draw() -> void:
	if pieza>=0:
		_dibujar_vajilla()
	elif humo>0:
		gesto.dibujar(self,cuenta,humo)

func _dibujar_vajilla() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("07100fbd"))
	draw_set_transform(size*.5)
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color("264748")
	caja.border_color = Color("a7a692")
	caja.set_corner_radius_all(49)
	caja.set_border_width_all(9)
	draw_style_box(caja,Rect2(-296,-189,592,378))
	for i in 5:
		draw_arc(Vector2(-205,15),46.0-8*i,0,TAU,40,Color("182927"),3.0)
	var tono := Color("cce0d9")
	if pieza == 0:
		draw_circle(Vector2.ZERO,143,Color("f3dec4"))
		draw_arc(Vector2.ZERO,130,0,TAU,100,Color("aa7245"),4.0)
		draw_arc(Vector2.ZERO,108,0,TAU,100,Color("c6a989"),3.5)
	elif pieza == 1:
		draw_colored_polygon(PackedVector2Array([Vector2(-85,-113),Vector2(85,-113),Vector2(68,118),Vector2(-68,118)]),tono)
		draw_line(Vector2(-67,111),Vector2(67,111),Color("748e8b"),6)
		draw_line(Vector2(-70,-95),Vector2(-55,95),Color.WHITE,7)
	else:
		draw_line(Vector2(0,20),Vector2(0,116),tono,14)
		draw_line(Vector2(-67,118),Vector2(67,118),tono,12)
		draw_circle(Vector2(0,-44),96,tono)
		draw_line(Vector2(-71,-109),Vector2(71,-109),Color.WHITE,5)
	for p in marcas:
		draw_circle(p,17,Color("925327"))
		draw_circle(p+Vector2(11,13),8,Color("a66732"))
		draw_circle(p-Vector2(16,7),5,Color("693315"))
	draw_rect(Rect2(puntero-Vector2(30,18),Vector2(60,38)),Color("ebbd54de"))
	draw_line(puntero+Vector2(-30,16),puntero+Vector2(30,16),Color("38734b"),8)
	var txt: String = PIEZAS[pieza]+"    ·    "+str(pieza+1)+" / 3"
	draw_string(ThemeDB.fallback_font,Vector2(-326,-217),txt,HORIZONTAL_ALIGNMENT_CENTER,652,24,Color("ffe6bd"))
	draw_string(ThemeDB.fallback_font,Vector2(-410,232),"Arrastrá sobre las manchas o usá E para frotar    ·    Esc para salir",HORIZONTAL_ALIGNMENT_CENTER,820,18,Color("ffe6bd"))

func pitada(n: int) -> void:
	humo = Pitada.DURACION
	cuenta = n
	queue_redraw()

func _process(delta: float) -> void:
	if humo > 0:
		gesto.avanzar(delta)
		humo = maxf(0,humo-delta)
		queue_redraw()
