extends RefCounted
## Port de en-mano.js. El paño se mueve en las coordenadas del cristal web
## (400 × 800). Se conserva la misma silueta de muñeca en ambas texturas.
const PULSO := preload("res://datos/agarre/pulso.webp")
const PANO := preload("res://datos/agarre/panuelo.webp")
const CRISTAL := preload("res://datos/agarre/cristal.png")
const AGUA := preload("res://datos/agarre/agua.png")
const VIDRIO := Rect2(0,-18,304,616)
const BRAZO := Vector2(2.17872,1.52684) * VIDRIO.size
const MANO := Rect2(VIDRIO.position - Vector2(0.4404,0.0815)*VIDRIO.size,BRAZO)
const ESCALA := VIDRIO.size / Vector2(400,800)
const TRAPO := Rect2(-Vector2(0.7676,0.1393)*BRAZO,BRAZO)
const DURACION := 1.43
const TIEMPOS := [0.0,0.18,0.31,0.53,0.64,0.77,0.9,1.0]
const POSTURAS := [Vector3(-170,1400,-34),Vector3(86,741,-22),Vector3(162,456,-16),
	Vector3(258,154,-19),Vector3(218,141,-25),Vector3(237,452,-15),Vector3(165,818,-11),Vector3(-68,1360,-6)]

class Gota:
	var p: Vector2
	var radio: float
	var freno: float
	var perfil: int
	var velocidad := 0.0
	var edad := 0.0

var gotas: Array[Gota] = []
var azar := RandomNumberGenerator.new()
var humedad := 0.0
var siguiente := 6.4
var demora := 0.0
var acumulado := 0.0
var pasada := -1.0
var contacto := Vector3.ZERO
var paso := 0.0
var pulso := 0.0
var amplitud := 0.0
var apoyo := 1.0
var salto := 0.0
var anterior := Vector2.ZERO
var tono := Color.WHITE

func alzar(f) -> void:
	anterior=f.posicion()
	gotas.clear()
	acumulado=0.0
	humedad=0.0
	pasada=-1.0
	siguiente=azar.randf_range(6.1,7.5)
	amplitud=0.0
	salto=0.0
	demora=0.0
	tono=_luz(f)

func _luz(f) -> Color:
	if f.dentro:
		return Color(0.96,0.81,0.69)
	var h: float=f.juego.ambiente.minutos/60.0
	var dia := smoothstep(5.65,7.0,h)*(1.0-smoothstep(18.8,20.1,h))
	var luz := Color(0.61,0.65,0.77).lerp(Color.WHITE,dia)
	return luz.lerp(Color(0.78,0.85,0.90)*Color(luz.r,luz.g,luz.b),f.juego.ambiente.lluvia)

func avanzar(f,dt:float) -> void:
	demora=maxf(0.0,demora-dt)
	pulso+=dt
	var p: Vector2=f.posicion()
	var d := p.distance_to(anterior)
	anterior=p
	var v := minf(1.65,d/maxf(dt*2.5,0.01))
	paso+=minf(d/1.05,0.42)*PI
	amplitud=lerpf(amplitud,v,1.0-exp(-dt*11.0))
	salto=lerpf(salto,clampf(f.juego.jugador.velocity.y,-4.0,4.0),1.0-exp(-dt*12.0))
	tono=tono.lerp(_luz(f),1.0-exp(-dt*5.0))
	var quieto: bool=VIDRIO.has_point(f.vista.local(f.mouse)) or f.app=="buscar" or f.dedo
	apoyo=move_toward(apoyo,0.0 if quieto else 1.0,dt*7.0)
	var lluvia:float=0.0 if f.dentro else f.juego.ambiente.lluvia
	if lluvia>0.035 or not gotas.is_empty():
		_llover(dt,lluvia)
		if humedad>=siguiente and demora<=0 and f.app!="buscar" and not f.dedo:
			secar()
	if pasada>=0.0:
		_limpiar(dt)

func matriz(tamano:Vector2,progreso:float) -> Transform2D:
	# La muñeca pivota desde abajo a la derecha. Al apuntar se estabiliza
	# gradualmente sin alterar la correspondencia de los botones.
	var escala:=minf(1.28,minf(tamano.y/770.0,tamano.x/475.0))
	var falta:=1.0-progreso
	var rebote:=sin(progreso*PI)*smoothstep(0.35,0.91,progreso)
	var h:=amplitud*2.6
	var marcha:=Vector2(h*sin(paso),h*sin(paso*2.0-0.4)+salto*1.8+0.95*sin(pulso*1.86))
	var giro:=0.365*falta-0.05*rebote+0.006*amplitud*sin(paso+0.4)*apoyo
	var base:=tamano-Vector2(449,692)*escala
	var pivote:=Vector2(326,694)
	var ajuste:=Vector2(95,895)*falta-Vector2(6,50)*rebote+marcha*apoyo
	var m:=Transform2D(giro,Vector2.ONE*escala*Vector2(1.0-0.13*falta,1.0-0.32*falta),0.0,Vector2.ZERO)
	m.origin=base+(ajuste+pivote)*escala-m.basis_xform(pivote)
	return m

func _llover(dt:float,lluvia:float) -> void:
	if lluvia>0.035:
		if humedad==0 and gotas.is_empty():
			acumulado+=16*lluvia
		humedad+=dt*lluvia
		acumulado+=dt*lluvia*(12.0+6.0*amplitud)
		while acumulado>=1:
			acumulado-=1
			if gotas.size()>=135:
				continue
			var g:=Gota.new()
			g.p=Vector2(azar.randf_range(19,381),azar.randf_range(36,763))
			g.radio=1.2+9.5*pow(azar.randf(),3.5)
			g.perfil=azar.randi_range(0,4)
			g.freno=azar.randf_range(0.3,3.1)
			gotas.append(g)
	else:
		humedad=0.0
	for i in range(gotas.size()-1,-1,-1):
		var g:=gotas[i]
		g.edad+=dt
		if lluvia<=0.035 or g.edad>13:
			g.radio-=dt*(0.8+g.radio*0.52)
		if g.radio>5.7 and g.edad>=g.freno:
			g.velocidad=minf(145.0,g.velocidad+dt*(g.radio-4.0)*57.0)
			var recorrido:=dt*g.velocidad
			g.p.y+=recorrido
			g.p.x+=sin(g.p.y*0.045+g.perfil)*recorrido*0.055
			g.radio-=recorrido*0.016
		if g.p.y>764 or g.radio<0.55:
			gotas.remove_at(i)

func secar() -> void:
	if pasada>=0 or gotas.is_empty():
		return
	pasada=0.0
	siguiente=azar.randf_range(9.2,13.2)
	humedad=0.0
	contacto=POSTURAS[0]

func _postura(t:float) -> Vector3:
	var i:=1
	while i<TIEMPOS.size()-1 and TIEMPOS[i]<t:
		i+=1
	var u:=inverse_lerp(TIEMPOS[i-1],TIEMPOS[i],t)
	return POSTURAS[i-1].cubic_interpolate(POSTURAS[i],POSTURAS[maxi(0,i-2)],POSTURAS[mini(i+1,7)],u)

func _limpiar(dt:float) -> void:
	# Subdividir la curva evita dejar franjas mojadas a pocos cuadros por segundo.
	var fin:=minf(1.0,pasada+dt/DURACION)
	const RADIO:=Vector2(200,161)
	while pasada<fin:
		pasada=minf(fin,pasada+0.022)
		var a:=Vector2(contacto.x,contacto.y)/RADIO
		contacto=_postura(pasada)
		var b:=Vector2(contacto.x,contacto.y)/RADIO
		if pasada>0.14 and pasada<0.91:
			for i in range(gotas.size()-1,-1,-1):
				var p:=gotas[i].p/RADIO
				if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a,b))<1.0:
					gotas.remove_at(i)
	if pasada>=1.0:
		pasada=-1.0

func vidrio(v:Node2D,base:Transform2D) -> void:
	v.draw_texture_rect(CRISTAL,VIDRIO,false)
	for g in gotas:
		var r:=g.radio*1.43*ESCALA*Vector2(1,1.0+g.velocidad*0.003)
		var c:=VIDRIO.position+g.p*ESCALA
		v.draw_texture_rect_region(AGUA,Rect2(c-r,2*r),Rect2(g.perfil*84,0,84,84),Color(1,1,1,0.94*smoothstep(0.0,0.1,g.edad)))
	if pasada>=0:
		var c:=VIDRIO.position+Vector2(contacto.x,contacto.y)*ESCALA
		v.draw_set_transform_matrix(base*Transform2D(deg_to_rad(contacto.z),c))
		v.draw_texture_rect(PANO,Rect2(TRAPO.position+Vector2(5,8),BRAZO),false,Color(0.04,0.025,0.06,0.24))
		v.draw_texture_rect(PANO,TRAPO,false,tono)
