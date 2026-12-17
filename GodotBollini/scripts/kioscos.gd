extends RefCounted
## Un único modelo de mostrador y vendedor para todas las sucursales.
## La geometría se comparte con el contraplano del diálogo de Bollini.
const DIR := "res://datos/vendedor/"
const ANCHO := 4.6545
const FONDO := 3.11
const ALTO := 3.226
const LADO := 64.0
const CENTRO := Vector2(12.5,-4.3)
const RADIO := 1500.0
const COLOR_METAL := Color(0.19,0.24,0.23,0.48)
const COLOR_ORO := Color(0.83,0.58,0.29,0.48)
var _local: ArrayMesh
var _luz: ArrayMesh
var _pared := ShaderMaterial.new()
var _derrame := ShaderMaterial.new()

func preparar(_ciudad, _plano: Image) -> void:
	_pared.shader = preload("res://scripts/kiosco.gdshader")
	_pared.set_shader_parameter("atlas",load(DIR+"mostrador.webp"))
	_derrame.shader = preload("res://scripts/kiosco_luz.gdshader")
	_local = _construir()
	_luz = _luz_vereda()

func iluminar(noche: float,lluvia: float) -> void:
	for m in [_pared,_derrame]:
		m.set_shader_parameter("noche",noche)
		m.set_shader_parameter("lluvia",lluvia)

func _construir() -> ArrayMesh:
	var archivo := FileAccess.open(DIR+"vendedor.bin",FileAccess.READ)
	if not archivo or archivo.get_length()%240!=0:
		push_error("No se pudo reconstruir el kiosco de la planta baja")
		return null
	var n := archivo.get_length()/60
	var v := archivo.get_buffer(n*12).to_vector3_array()
	var uv := archivo.get_buffer(n*8).to_vector2_array()
	var colores := archivo.get_buffer(n*16).to_color_array()
	# Los cuatro pesos de los labios se usan en el diálogo. En la calle sólo
	# hacen falta las cejas y los párpados, guardados en el segundo canal de UV.
	archivo.seek(archivo.get_position()+n*16)
	var gesto := archivo.get_buffer(n*8).to_vector2_array()
	archivo.close()
	var actor := false
	for i in n:
		var vertice := v[i]
		var tono := colores[i]
		# El mostrador original está centrado sobre el comerciante. Llevar
		# el origen al centro exacto del vano al nivel de la vereda.
		v[i] = vertice+Vector3(1.06,0,0.36725)
		if tono.a>0.5:
			actor = true
		elif actor:
			tono.a = 0.80
		elif vertice.y>2.44 and vertice.x<-.97:
			tono.a = 0.60
		colores[i] = tono
	# Remates exteriores sobre la junta de la mampostería con la persiana.
	# No proyectar sobre la acera el volumen del local ni las góndolas.
	var blanco := Vector2(8./3072.,1.-8./2308.)
	for signo in [-1.0,1.0]:
		var borde: float = signo*ANCHO*.5
		_faja(v,uv,gesto,colores,blanco,borde-.055,borde+.055,0.,ALTO+.033,-.019,COLOR_METAL)
		_faja(v,uv,gesto,colores,blanco,borde-.007,borde+.007,.025,ALTO,-.024,COLOR_ORO)
	_faja(v,uv,gesto,colores,blanco,-ANCHO*.5-.055,ANCHO*.5+.055,ALTO-.02,ALTO+.036,-.029,COLOR_METAL)
	_faja(v,uv,gesto,colores,blanco,-ANCHO*.5,ANCHO*.5,ALTO-.009,ALTO+.001,-.035,COLOR_ORO)
	var indices := PackedInt32Array()
	indices.resize(v.size()/4*6)
	var t:=0
	for i in range(0,v.size(),4):
		indices[t] = i
		indices[t+1] = i+1
		indices[t+2] = i+2
		indices[t+3] = i
		indices[t+4] = i+2
		indices[t+5] = i+3
		t += 6
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = gesto
	a[Mesh.ARRAY_COLOR] = colores
	a[Mesh.ARRAY_INDEX] = indices
	var malla:=ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	malla.surface_set_material(0,_pared)
	return malla

func _faja(v:PackedVector3Array, uv:PackedVector2Array, expresion:PackedVector2Array, tonos:PackedColorArray, blanco:Vector2, a:float, b:float, y:float, h:float, x:float, color:Color) -> void:
	v.append_array(PackedVector3Array([Vector3(x,y,a),Vector3(x,y,b),Vector3(x,h,b),Vector3(x,h,a)]))
	for _i in 4:
		uv.append(blanco)
		expresion.append(Vector2.ZERO)
		tonos.append(color)

func _luz_vereda() -> ArrayMesh:
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(.0,.012,-.79),Vector3(.0,.012,.79),
			Vector3(-2.95,.012,.79),Vector3(-2.95,.012,-.79)])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0,1,2,0,2,3])
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	m.surface_set_material(0,_derrame)
	return m

func agregar(nodo: StaticBody3D,k: Vector2i,datos: PackedByteArray,cantidad: int) -> void:
	if not _local:
		return
	for i in cantidad:
		var t:=i*14
		if datos[t+12]!=22:
			continue
		var a:=Vector2(datos.decode_s16(t),datos.decode_s16(t+2))*.01
		var b:=Vector2(datos.decode_s16(t+4),datos.decode_s16(t+6))*.01
		var p:=(a+b)*.5
		if (Vector2(k)*LADO+p).distance_squared_to(CENTRO)>RADIO*RADIO:
			continue
		var ancho:=(b-a).length()
		var e:=(b-a)/ancho
		# La cara mira hacia -X local. La dirección a→b determina su derecha.
		var base:=Basis(Vector3(e.y,0.,-e.x),Vector3.UP,Vector3(e.x,0.,e.y))
		var origen:=Vector3(p.x,0.,p.y)
		var alto:=datos.decode_u16(t+8)*.01
		var local:=MeshInstance3D.new()
		local.name="Kiosco24h_"+str(i)
		local.mesh=_local
		local.transform=Transform3D(base.scaled_local(Vector3(1.55/FONDO,alto/ALTO,ancho/ANCHO)),origen)
		local.visibility_range_end=106.
		local.visibility_range_end_margin=4.
		local.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.add_child(local)
		var reflejo:=MeshInstance3D.new()
		reflejo.name="ReflejoKiosco_"+str(i)
		reflejo.mesh=_luz
		reflejo.transform=Transform3D(base.scaled_local(Vector3(1.,1.,ancho)),origen)
		reflejo.visibility_range_end=60.
		reflejo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.add_child(reflejo)
