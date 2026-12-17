extends Node2D
const tinta := Color("142d31")
const oro := Color("ddb464")
const crema := Color("f5edcf")
const rojo := Color("af3929")
const petroleo := Color("245b61")
const centro := Vector2(152,200)
var f
var size: Vector2
var exterior: Texture2D
var interior: Texture2D
var ciudad: Texture2D
const Agarre := preload("res://scripts/agarre.gd")
const POSTAL := preload("res://datos/agarre/postal.webp")
const ICONOS := preload("res://datos/agarre/iconos.png")
var mano := Agarre.new()
var matriz := Transform2D.IDENTITY
var inversa := Transform2D.IDENTITY

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

func local(p: Vector2) -> Vector2:
	return inversa*p

func letra(t: String,x: float,y: float,n: int,c:=crema,izq:=false) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
	draw_string(font,Vector2(x if izq else x-w/2,y),t,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)

func caja(r: Rect2,c: Color,b:=10) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color=c
	s.set_corner_radius_all(b)
	draw_style_box(s,r)

func boton(id: String,t: String,x: int,y: int,w: int,h: int,c:=petroleo,n:=14) -> void:
	var r := Rect2(x,y,w,h)
	f.botones[id]=r
	caja(r,c.lightened(0.18) if r.has_point(local(f.mouse)) else c,9)
	letra(t,x+w*0.5,y+h*0.5+n*0.35,n,crema)

func _draw() -> void:
	if not f or not f.juego:
		return
	var p: Vector2 = f.posicion()
	if f.progreso<0.03 and f.mini:
		_disco(p)
	if f.progreso<=0.0:
		return
	f.botones.clear()
	matriz=mano.matriz(size,f.progreso)
	inversa=matriz.affine_inverse()
	draw_set_transform_matrix(matriz)
	draw_texture_rect(Agarre.PULSO,Agarre.MANO,false,mano.tono)
	if f.app=="inicio":
		draw_texture_rect(POSTAL,Agarre.VIDRIO,false)
	else:
		caja(Agarre.VIDRIO,tinta,37)
	_estado()
	match f.app:
		"inicio": _inicio()
		"mapa": _mapa(p)
		"buscar": _buscador()
		"bici": _bici()
		"ajustes": _ajustes()
		"reloj": _reloj()
	boton("inicio","Inicio",22,526,100,39,Color("344952eb"))
	boton("bajar","Guardar celular",130,526,152,39,Color("344952eb"))
	caja(Rect2(106,584,92,4),Color("f0f2f6cb"),2)
	mano.vidrio(self,matriz)
	draw_set_transform(Vector2.ZERO)
	var m: Vector2=f.mouse
	var cursor := PackedVector2Array([m,m+Vector2(6,21),m+Vector2(10,12),m+Vector2(20,9),m])
	draw_colored_polygon(cursor.slice(0,4),crema)
	draw_polyline(cursor,tinta,2.0,true)

func _estado() -> void:
	letra(f.juego.ambiente.hora(),48,8,13,Color.WHITE)
	caja(Rect2(115,-9,74,19),Color("030408"),10)
	draw_circle(Vector2(178,0.5),4.1,Color("151d2e"),true,-1,true)
	draw_circle(Vector2(179,0),1.8,Color("304057"),true,-1,true)
	for i in 4:
		caja(Rect2(219+i*4,4-i*2,3,3+i*2),Color.WHITE,1)
	for i in 3:
		draw_arc(Vector2(245,7),3+3*i,-PI*0.75,-PI*0.25,12,Color.WHITE,1.45,true)
	caja(Rect2(259,-3,20,11),Color.WHITE,3)
	caja(Rect2(260,-2,18,9),Color("142031"),2)
	caja(Rect2(261,-1,13,7),Color.WHITE,1)
	caja(Rect2(280,0,2,5),Color.WHITE,1)

func _inicio() -> void:
	letra(f.juego.ambiente.hora(),152,99,58,Color.WHITE)
	letra("La Dama" if f.dentro else "Recoleta",152,126,16,Color.WHITE)
	var apps:=["mapa","bici","reloj","ajustes"]
	var titulos:=["Mapa","EcoBici","Reloj","Ajustes"]
	for i in 4:
		var r:=Rect2(12+70*i,409,70,89)
		f.botones[apps[i]]=r
		var c:=Vector2(r.get_center().x,441)
		if r.has_point(local(f.mouse)):
			c.y-=3.0
		caja(Rect2(c-Vector2(25,22),Vector2(50,50)),Color("00000055"),13)
		draw_texture_rect_region(ICONOS,Rect2(c-Vector2(25,25),Vector2(50,50)),Rect2(i*192,0,192,192))
		if i==2:
			var t:float=f.juego.ambiente.minutos
			draw_line(c,c+Vector2.UP.rotated(t*TAU/720.0)*11,Color("121621"),3,true)
			draw_line(c,c+Vector2.UP.rotated(t*TAU/60.0)*15,Color("121621"),2,true)
			draw_circle(c,2,Color("ef602b"),true,-1,true)
		letra(titulos[i],c.x,c.y+46,14,Color("091020"))
		letra(titulos[i],c.x,c.y+45,14,Color.WHITE)

func _bici() -> void:
	letra("EcoBici",152,79,26,oro)
	draw_circle(Vector2(152,192),79,Color("577131"))
	var a := Vector2(117,207)
	var b := Vector2(187,207)
	for r in [a,b]:
		draw_arc(r,22,0,TAU,48,crema,3,true)
	draw_polyline(PackedVector2Array([a,Vector2(135,173),Vector2(152,207),a]),crema,3,true)
	draw_polyline(PackedVector2Array([Vector2(135,173),Vector2(172,173),Vector2(152,207)]),crema,3,true)
	draw_line(b,Vector2(165,157),crema,3,true)
	draw_line(Vector2(129,170),Vector2(141,170),crema,4,true)
	draw_line(Vector2(165,157),Vector2(177,157),crema,3,true)
	letra("Pacheco de Melo",152,304,20)
	letra("Estación simulada en Bollini",152,329,14,oro)
	letra("7 bicicletas · 7 anclajes libres",152,367,15)
	letra("Alquiler en desarrollo",152,391,14)
	if not f.dentro:
		boton("ir_bici","Ver en el mapa",28,425,248,47,Color("577131"))
	else:
		letra("Salí al pasaje para ver la ruta",152,451,14,oro)

func _reloj() -> void:
	var reloj = f.juego.ambiente
	letra("Día %d" % reloj.dia,152,83,18,oro)
	var c:=Vector2(152,175)
	draw_circle(c,74,crema)
	draw_arc(c,73,0,TAU,64,oro,4,true)
	for i in 12:
		var d:=Vector2.from_angle(i*TAU/12.0)
		draw_line(c+d*61,c+d*69,tinta,3,true)
	draw_line(c,c+Vector2.UP.rotated(reloj.minutos*TAU/720.0)*36,tinta,5,true)
	draw_line(c,c+Vector2.UP.rotated(reloj.minutos*TAU/60.0)*55,rojo,3,true)
	draw_circle(c,5,oro)
	letra(reloj.hora(),152,293,30)
	letra("%d min por segundo" % int(reloj.ritmo),152,321,15,oro)
	boton("hora","Adelantar la hora",24,345,256,43)
	boton("ritmo","Cambiar velocidad",24,395,256,43)
	var climas := {"auto":"Automático","lluvia":"Lluvia","seco":"Despejado"}
	boton("clima","Clima   ·   "+climas.get(reloj.modo,"Automático"),24,445,256,43)

func _ajustes() -> void:
	letra("Ajustes del mapa",152,98,22)
	boton("mini","Minimapa    ·    "+("Visible" if f.mini else "Oculto"),24,137,256,50)
	boton("audio","Sonido    ·    "+("Silencio" if f.juego.ambiente.silencio else "Activo"),24,195,256,50)
	letra("Con el celular abierto",152,292,17,oro)
	letra("WASD para caminar",152,328,15)
	letra("Botón derecho para mirar",152,353,15)
	letra("M para guardar",152,378,15)
	if f.destino!="":
		boton("cancelar","Cancelar recorrido",24,435,256,45,rojo)

func _amplio() -> bool:
	return f.lejano(f.lugares[f.elegido]) or (f.destino!="" and f.lejano(f.lugares[f.destino]))

func _escala() -> float:
	if _amplio():
		var d:float=f.posicion().distance_to(f.lugares[f.elegido])
		return clampf(108.0/maxf(d,1.0),0.39,0.64)
	return 11.0 if f.dentro else 2.0

func punto(p: Vector2) -> Vector2:
	var o: Vector2=f.posicion() if _amplio() else Vector2(2.5,-10) if f.dentro else Vector2.ZERO
	return centro + (p-o)*_escala()

func _papel(c: Vector2,o: Vector2,k: float,radio: float) -> void:
	var amplio: bool = f.fuera if radio>0 else _amplio()
	var tx: Texture2D=ciudad if amplio else interior if f.dentro else exterior
	var r:=2048.0 if amplio else 23.0 if f.dentro else 96.0
	var offset:=Vector2(2.5,-10) if f.dentro else Vector2.ZERO
	var pts:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var disco:=radio>0
	for i in (84 if disco else 4):
		var m: Vector2=Vector2.from_angle(i*TAU/84.0)*radio if disco else [Vector2(-132,-121),Vector2(132,-121),Vector2(132,121),Vector2(-132,121)][i]
		pts.append(c+m)
		uv.append((o+m/k-offset)/(2*r)+Vector2(0.5,0.5))
	draw_polygon(pts,PackedColorArray([Color.WHITE]),uv,tx)

func _flecha(c: Vector2,grande:=false) -> void:
	var p:=PackedVector2Array()
	var tam:=1.05 if grande else 0.9
	for v in [Vector2(0,-13),Vector2(8,10),Vector2(0,5),Vector2(-8,10)]:
		p.append(c + v.rotated(-f.juego.jugador.rotation.y)*tam)
	draw_colored_polygon(p,rojo)
	p.append(p[0])
	draw_polyline(p,crema,1.8,true)

func _linea(c: Vector2,o: Vector2,k: float,r: float) -> void:
	var ruta: PackedVector2Array=f.ruta
	if ruta.size()<2:
		return
	var puntos:=PackedVector2Array([c+(f.posicion()-o)*k])
	for i in range(1,ruta.size()):
		var v: Vector2 = (ruta[i]-o)*k
		if v.length()>=r:
			puntos.append(c+v.limit_length(r))
			break
		puntos.append(c+v)
	draw_polyline(puntos,crema,5.5,true)
	draw_polyline(puntos,petroleo,3.0,true)
	draw_circle(puntos[-1],4,rojo)

func _disco(p: Vector2) -> void:
	var c:=size-Vector2(113,118)
	var k:=0.67 if f.fuera else 9.0 if f.dentro else 2.75
	draw_circle(c,88,tinta)
	draw_circle(c,85,oro)
	draw_circle(c,83,Color("5c3c2d"))
	_papel(c,p,k,79)
	_linea(c,p,k,74)
	for i in 36:
		var dir:=Vector2.from_angle(i*TAU/36.0)
		draw_line(c+dir*(72 if i%3==0 else 76),c+dir*81,Color("654d2f"),2)
	draw_circle(c-Vector2(0,75),11,tinta)
	letra("N",c.x,c.y-70,13,oro)
	_flecha(c,true)
	var leyenda := ""
	if f.destino!="":
		leyenda = "Sin ruta" if f.ruta.is_empty() else "%s · %d m" % [f.destino.left(15),ceili(f.metros)]
	elif f.fuera:
		leyenda="Bollini · %d m" % ceili(p.distance_to(f.lugares["La Dama"]))
	if leyenda!="":
		caja(Rect2(c.x-96,c.y+77,192,28),tinta,10)
		letra(leyenda,c.x,c.y+96,13)
	if f.fuera and f.destino=="":
		var v: Vector2=f.lugares["La Dama"]-p
		draw_circle(c+(v*k).limit_length(66),7,tinta)
		draw_circle(c+(v*k).limit_length(66),4,oro)

func _mapa(p: Vector2) -> void:
	if f.dentro:
		letra("La Dama",152,65,20)
	else:
		letra(str(f.elegido).left(19),103,62,14)
		boton("buscar","Buscar",192,39,91,32,petroleo,14)
	var o: Vector2=p if _amplio() else Vector2(2.5,-10) if f.dentro else Vector2.ZERO
	_papel(centro,o,_escala(),0)
	_linea(centro,o,_escala(),116 if _amplio() else 188)
	for q in f.lugares:
		var v:=punto(f.lugares[q])
		if (_amplio() and q!=f.elegido) or (not _amplio() and f.lejano(f.lugares[q])):
			continue
		if _amplio():
			v=centro+(v-centro).limit_length(110)
		draw_circle(v,7 if q==f.elegido else 4,tinta)
		draw_circle(v,5 if q==f.elegido else 2,rojo if q==f.elegido else oro)
	draw_circle(Vector2(267,98),11,tinta)
	letra("N",267,103,13)
	_flecha(punto(p))
	var i:=0
	for q in f.fijos:
		boton(q,q,20+i%2*135,325+floori(i/2.0)*27,129,24,Color("964323") if f.elegido==q else Color("305356"),13)
		i+=1
	var guia: String=f.aviso
	if guia=="":
		if f.elegido==f.destino:
			guia=("Guía directa" if f.red.directa and _amplio() else "A pie")+"  ·  %d m" % ceili(f.metros)
		else:
			guia="En línea recta  ·  %d m" % ceili(p.distance_to(f.lugares[f.elegido]))
	letra(guia,152,451,14,oro)
	if f.destino==f.elegido:
		boton("cancelar","Quitar ruta",23,461,123,41,rojo,14)
	else:
		boton("seguir","Cómo llegar",23,461,123,41,petroleo,14)
	boton("viaje","Viaje rápido",152,461,129,41,Color("93542f"),14)

func _buscador() -> void:
	boton("mapa","Volver",20,45,90,30)
	letra("Buscar en el barrio",202,66,15)
	caja(Rect2(20,88,264,42),crema,8)
	letra("Calle, altura o lugar" if f.consulta.is_empty() else f.consulta+"|",30,115,15,tinta,true)
	for i in f.resultados.size():
		var r: Array = f.resultados[i]
		boton("ir_"+str(i),str(r[0]).left(24)+" · "+str(roundi(r[2]))+" m",20,143+44*i,264,39,petroleo,13)
	if f.resultados.is_empty(): letra("Sin coincidencias en el radio",152,204,15)
	letra("Elegí una cuadra o un lugar",152,477,14,oro)
