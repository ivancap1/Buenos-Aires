extends RefCounted
## Tres luminarias y tres semáforos compartidos por todo el barrio.
## La animación de las ópticas y los falsos derrames se evalúa en la GPU.

const GRAFITO := Color("#2b2d31")
const VERDE := Color("#293d3b")
const LATON := Color("#977243")
const PLOMO := Color("#454c4f")
const AMBAR := Color("#ffb624")
const PIZARRA := Color("#30363c")
const NEGRO := Color("#11161b")
const ACERO := Color("#70767a")
const BRAZO := [0.0,0.93,1.53]
const ALTURA := [4.16,4.63,6.26]
var _plano:Image
var _piezas:=ShaderMaterial.new()
var _luz:=ShaderMaterial.new()
var _modelos:Array[ArrayMesh]=[]

func preparar(_ciudad, plano:Image)->void:
	_plano=plano
	_piezas.shader=preload("res://scripts/farol.gdshader")
	_piezas.set_shader_parameter("opticas",preload("res://datos/alumbrado/opticas.png"))
	_luz.shader=preload("res://scripts/farol_halo.gdshader")
	_modelos.clear()
	for i in 3:
		_farol(i)
		_modelos.append(_malla(_piezas))
	for i in 3:
		_semaforo(i)
		_modelos.append(_malla(_piezas))

func iluminar(noche:float,lluvia:float)->void:
	for mat in [_piezas,_luz]:
		mat.set_shader_parameter("noche",noche)
		mat.set_shader_parameter("lluvia",lluvia)

func _calzada(p:Vector2)->Vector2:
	var suma:=Vector2.ZERO
	for i in 16:
		var r:=Vector2.from_angle(i*TAU/16.0)
		var px:Vector2i=Vector2i((p+r*2.6).round())+_plano.get_size()/2
		if absf(_plano.get_pixelv(px).r-80./255.)<0.05:
			suma+=r
	return suma.normalized() if suma.length_squared()>0.8 else Vector2.ZERO

func agregar(nodo:StaticBody3D,k:Vector2i,datos:PackedByteArray,cantidad:int)->void:
	var lotes:=[[],[],[],[],[],[]]
	var focos:=[]
	for i in cantidad:
		var t:=i*14
		var tipo:=datos[t+12]
		if tipo!=29 and tipo!=37 and tipo!=38:
			continue
		# De los dos cartones ortogonales del conversor, tomar uno solo.
		if tipo==29 and datos.decode_s16(t+2)!=datos.decode_s16(t+6):
			continue
		var a:=Vector2(datos.decode_s16(t),datos.decode_s16(t+2))*.01
		var b:=Vector2(datos.decode_s16(t+4),datos.decode_s16(t+6))*.01
		var p:=(a+b)*.5
		var mundo:=Vector2(k)*64.+p
		var origen:=Vector3(p.x,0.,p.y)
		var eje:=Vector3.RIGHT
		var modelo:=0
		var extra:=Color.BLACK
		if tipo==29:
			var d:=_calzada(mundo)
			var azar:=absi(hash(Vector2i(mundo*10.)))
			if d!=Vector2.ZERO:
				eje=Vector3(d.x,0.,d.y)
				modelo=absi(hash(Vector2i((mundo/64.).floor())))%3
			var falla:=azar%1000<75
			extra.r=float(falla)
			var centro:=origen+eje*float(BRAZO[modelo])+Vector3.UP*float(ALTURA[modelo])
			focos.append([centro,0.,1.,falla])
		else:
			var d:=(b-a).normalized()
			eje=Vector3(d.x,0.,d.y)
			var fase:=datos[t+13]
			# El conversor reserva el poste corto en esquinas sin vuelo sobre la calle.
			modelo=3 if datos.decode_u16(t+8)==370 else 3+maxi(0,fase%5-2)
			extra=Color(fase/255.,float(tipo-37),0.)
		var base:=Basis(eje,Vector3.UP,eje.cross(Vector3.UP))
		lotes[modelo].append([Transform3D(base,origen),extra])
	for i in lotes.size():
		var grupo:Array=lotes[i]
		if grupo.is_empty():
			continue
		var lote:=MultiMesh.new()
		lote.mesh=_modelos[i]
		lote.transform_format=MultiMesh.TRANSFORM_3D
		lote.use_custom_data=true
		lote.instance_count=grupo.size()
		for j in grupo.size():
			lote.set_instance_transform(j,grupo[j][0])
			lote.set_instance_custom_data(j,grupo[j][1])
		var inst:=MultiMeshInstance3D.new()
		inst.name=("Alumbrado" if i<3 else "Semaforos")+str(i)
		inst.multimesh=lote
		inst.visibility_range_end=112.0
		inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.add_child(inst)
	halos(nodo,focos)

## [centro local de tulipa, altura local de piso, escala, averiado].
## El pasaje usa el mapa de luces del propio pavimento.
func halos(nodo:Node3D,focos:Array,derrame:bool=true)->void:
	if focos.is_empty():
		return
	for foco in focos:
		var p:Vector3=foco[0]
		var escala:float=foco[2]
		var averiado:=float(foco[3])
		_cara(p,p,p,p,Color.WHITE,Vector2(3.85*escala,averiado))
		if derrame:
			p.y=float(foco[1])+.022
			_cara(p,p,p,p,Color.WHITE,Vector2(-10.*escala,averiado))
	var inst:=MeshInstance3D.new()
	inst.name="HalosFaroles"
	inst.mesh=_malla(_luz)
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.extra_cull_margin=6.
	inst.visibility_range_end=93.
	nodo.add_child(inst)

# Constructores de mallas indexadas. UV2 selecciona el material de cada pieza.
var _v:=PackedVector3Array()
var _c:=PackedColorArray()
var _uv:=PackedVector2Array()
var _uv2:=PackedVector2Array()
var _idx:=PackedInt32Array()

func _malla(material:Material)->ArrayMesh:
	var datos:=[]
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX]=_v
	datos[Mesh.ARRAY_COLOR]=_c
	datos[Mesh.ARRAY_TEX_UV]=_uv
	datos[Mesh.ARRAY_TEX_UV2]=_uv2
	datos[Mesh.ARRAY_INDEX]=_idx
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,datos)
	m.surface_set_material(0,material)
	_v.clear()
	_c.clear()
	_uv.clear()
	_uv2.clear()
	_idx.clear()
	return m

func _cara(a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color,modo:=Vector2.ZERO)->void:
	var i:=_v.size()
	_v.append_array(PackedVector3Array([a,b,c,d]))
	_uv.append_array(PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]))
	for j in 4:
		_c.append(color)
		_uv2.append(modo)
	_idx.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))

func _caja(p:Vector3,tam:Vector3,c:Color)->void:
	for i in 3:
		var x:=Vector3.ZERO
		var y:=Vector3.ZERO
		var z:=Vector3.ZERO
		x[i]=tam[i]*.5
		y[(i+1)%3]=tam[(i+1)%3]*.5
		z[(i+2)%3]=tam[(i+2)%3]*.5
		for s in [-1.,1.]:
			var q:Vector3=p+z*s
			var luz:float=[.95,.8,1.17 if s>0. else .56][i]
			_cara(q-x+y,q+x+y,q+x-y,q-x-y,c*luz)

func _tubo(traza:Array,r:float,c:Color,n:=6)->void:
	var previo:=[]
	for j in traza.size():
		var p:Vector3=traza[j]
		var avance:Vector3=(traza[mini(j+1,traza.size()-1)]-traza[maxi(0,j-1)]).normalized()
		var normal:=Vector3(avance.y,-avance.x,0.)
		var fila:=[]
		for i in n:
			var a:=i*TAU/n
			fila.append(p+r*(normal*cos(a)+Vector3.BACK*sin(a)))
		if j>0:
			for i in n:
				var u:=(i+1)%n
				_cara(previo[i],previo[u],fila[u],fila[i],c*(.91+.28*cos((i+.5)*TAU/n)))
		previo=fila

func _anillo(x:float,h:float,a:float,b:float,r:float,s:float,c:Color,n:=8)->void:
	for j in n:
		var p:=Vector3(cos(j*TAU/n),0.,sin(j*TAU/n))
		var q:=Vector3(cos((j+1)*TAU/n),0.,sin((j+1)*TAU/n))
		var base:=Vector3(x,h+a,0)
		var tapa:=Vector3(x,h+b,0)
		_cara(tapa+p*s,tapa+q*s,base+q*r,base+p*r,c*(.95+.29*cos((j+.5)*TAU/n)))

func _farol(tipo:int)->void:
	var c:Color=[VERDE,GRAFITO,PLOMO][tipo]
	var x:float=BRAZO[tipo]
	var h:float=ALTURA[tipo]
	var t:=h+(.29 if tipo else -.298)
	var perfil:=[
		[-.05,.08,.196,.196,c],[.08,.102,.196,.183,PLOMO],[.102,.247,.183,.177,c],
		[.247,.313,.177,.133,c],[.313,.824,.133,.097,c],[.824,.877,.097,.121,LATON],
		[.877,1.013,.121,.079,c],[1.013,t-.235,.079,.051,c],[t-.235,t-.195,.051,.085,LATON],
		[t-.195,t-.046,.085,.111,c],[t-.046,t,.111,.076,c],[t,t+.004,.076,.0,c]]
	for f in perfil:
		_anillo(0.,0.,f[0],f[1],f[2],f[3],f[4])
	if tipo:
		_tubo([Vector3(0,t-.03,0),Vector3(.1*x,t+.25,0),Vector3(.34*x,t+.39,0),Vector3(.81*x,t+.39,0),Vector3(x,t+.3,0),Vector3(x,t+.1,0)],.042,c)
		_tubo([Vector3(0,t-.31,0),Vector3(.29*x,t-.24,0),Vector3(.55*x,t+.06,0),Vector3(.71*x,t+.39,0)],.022,c,5)
		_anillo(x,t,.147,.23,.059,.059,LATON,6)
	for j in 6:
		var p:=Vector3(cos(j*TAU/6.),0.,sin(j*TAU/6.))
		var q:=Vector3(cos((j+1)*TAU/6.),0.,sin((j+1)*TAU/6.))
		var a:=Vector3(x,h+.238,0)
		var b:=Vector3(x,h-.228,0)
		_cara(a+p*.254,a+q*.254,b+q*.153,b+p*.153,Color.WHITE,Vector2(1.,x))
		var v:=p.cross(Vector3.UP)*.014
		_cara(a+p*.26-v,a+p*.26+v,b+p*.158+v,b+p*.158-v,GRAFITO)
	for f in [[.23,.259,.248,.303,GRAFITO],[.259,.28,.303,.285,LATON],[.28,.384,.285,.12,c],[.384,.438,.12,.048,c],[-.251,-.225,.177,.15,LATON],[-.32,-.251,.063,.177,c]]:
		_anillo(x,h,f[0],f[1],f[2],f[3],f[4],6)
	if tipo:
		_anillo(x,h,-.413,-.32,.003,.061,LATON,6)
	else:
		_anillo(x,h,.438,.497,.048,.061,LATON,6)
		_anillo(x,h,.497,.611,.061,.004,LATON,6)

func _cabezal(x:float,y:float,e:float)->void:
	var base:=Vector3(x,y,0.)
	_caja(base+Vector3.BACK*.20*e,Vector3(.465,1.23,.248)*e,AMBAR)
	# Tapas separadas y traba lateral de cada óptica.
	_caja(base+Vector3.BACK*.079*e,Vector3(.426,1.179,.014)*e,PIZARRA)
	for junta in [-.2,.2]:
		_caja(base+Vector3(0.,junta,.20)*e,Vector3(.47,.012,.25)*e,PIZARRA)
	for alto in [-.4,0.,.4]:
		_caja(base+Vector3(.235,alto,.287)*e,Vector3(.02,.075,.038)*e,PIZARRA)
	var p:=base+Vector3.BACK*.326*e
	var dx:=Vector3.RIGHT*.218*e
	var dy:=Vector3.UP*.60*e
	_cara(p-dx+dy,p+dx+dy,p+dx-dy,p-dx-dy,Color.WHITE,Vector2(2.,0.))
	for centro in [.4,0.,-.4]:
		var ant:=Vector3.ZERO
		var fin:=Vector3.ZERO
		for i in 9:
			var a:=(i-4)*PI/8.
			var origen:=base+Vector3(0.,centro*e,0.)
			var borde:=origen+Vector3(sin(a)*.192,cos(a)*.192,.325)*e
			var frente:=origen+Vector3(sin(a)*.177,cos(a)*.177,.391+.125*cos(a))*e
			if i>0:
				_cara(ant,borde,frente,fin,PIZARRA if i==4 or i==5 else NEGRO)
			ant=borde
			fin=frente

func _semaforo(tipo:int)->void:
	var col:Color=[AMBAR,PIZARRA,ACERO][tipo]
	var t:float=[3.63,6.54,4.41][tipo]
	_anillo(0.,0.,-.05,.16,.155,.145,PIZARRA)
	_anillo(0.,0.,.16,.31,.145,.099,col)
	_anillo(0.,0.,.31,t,.099,.081,col)
	_anillo(0.,0.,.48,.58,.102,.102,AMBAR if tipo else PIZARRA)
	_caja(Vector3(0.,.89,.09),Vector3(.087,.23,.021),PIZARRA)
	for h in [2.59,3.25]:
		_anillo(0.,h,0.,.052,.095,.095,ACERO)
		_caja(Vector3(0.,h+.026,.078),Vector3(.113,.052,.098),PIZARRA)
	if tipo:
		var x:=-2.67 if tipo==2 else -3.24
		if tipo==2:
			var codo:=[Vector3(0.,4.36,0.)]
			for i in 7:
				var a:=i*PI/12.
				codo.append(Vector3(1.45*(cos(a)-1.),4.4+1.45*sin(a),0.))
			codo.append(Vector3(x-.24,5.85,0.))
			_tubo(codo,.078,col,8)
		else:
			_tubo([Vector3(0.,5.92,0.),Vector3(x-.25,5.92,0.)],.06,col,8)
			_tubo([Vector3(0.,6.45,0.),Vector3(x-.1,5.93,0.)],.018,ACERO,4)
			_anillo(0.,0.,6.51,6.59,.106,.02,ACERO)
		var h:=5.03 if tipo==2 else 4.99
		_caja(Vector3(x,5.15,0.),Vector3(.11,1.55,.105),PIZARRA)
		_caja(Vector3(x,h,.054),Vector3(.667,1.634,.068),AMBAR)
		_caja(Vector3(x,h,.085),Vector3(.618,1.58,.012),NEGRO)
		_cabezal(x,h,1.2)
		_cabezal(0.,2.99,.86)
	else:
		_anillo(0.,0.,3.61,3.7,.094,.025,AMBAR)
		_cabezal(0.,2.97,1.)
	# Caja peatonal mirando hacia la senda.
	_caja(Vector3(-.179,2.135,0.),Vector3(.185,.45,.378),PIZARRA)
	var p:=Vector3(-.274,2.135,0.)
	var dx:=Vector3.BACK*.177
	var dy:=Vector3.UP*.207
	_cara(p-dx+dy,p+dx+dy,p+dx-dy,p-dx-dy,Color.WHITE,Vector2(3.,0.))
	_caja(Vector3(-.346,2.36,0.),Vector3(.153,.02,.393),NEGRO)
	for v in [-.19,.19]:
		_caja(Vector3(-.345,2.24,v),Vector3(.155,.24,.014),NEGRO)
	for h in [1.91,2.31]:
		_anillo(0.,h,.0,.042,.105,.105,ACERO)
