extends RefCounted
# Tramos peatonales de la v32, enlazados en las esquinas y recortados al barrio.
# Se descartan las ramas aisladas y se respeta el lado transitable de cada obra.
var red := AStar2D.new()
var trazado := PackedVector2Array()
var ultimo := Vector2.INF
var directa := false
var indice := 0
var calculos := 0

func _init() -> void:
	var archivo := FileAccess.open("res://datos/celu/veredas.bin",FileAccess.READ)
	if not archivo:
		return
	var cantidad := archivo.get_32()
	if cantidad<2 or archivo.get_length()<4+cantidad*8:
		return
	var vertices := archivo.get_buffer(cantidad*8).to_vector2_array()
	var aristas := archivo.get_buffer(archivo.get_length()-archivo.get_position()).to_int32_array()
	red.reserve_space(cantidad)
	for i in vertices.size():
		red.add_point(i,vertices[i])
	for i in range(0,aristas.size()-1,2):
		red.connect_points(aristas[i],aristas[i+1])

func anular() -> void:
	trazado.clear()
	ultimo=Vector2.INF
	indice=0
	directa=false

func _planificar(a: Vector2,b: Vector2) -> void:
	anular()
	calculos+=1
	ultimo=b
	if red.get_point_count()>0:
		var q := red.get_closest_point(a)
		var t := red.get_closest_point(b)
		if q>=0 and t>=0:
			trazado=red.get_point_path(q,t)
	if trazado.size()<2 or trazado[0].distance_to(a)>85 or trazado[-1].distance_to(b)>50:
		trazado=PackedVector2Array([a,b])
		directa=true
	else:
		# Evitar caminar hasta atrás para alcanzar el primer nodo de la red.
		var pie_a:=Geometry2D.get_closest_point_to_segment(a,trazado[0],trazado[1])
		var pie_b:=Geometry2D.get_closest_point_to_segment(b,trazado[-1],trazado[-2])
		trazado[0]=pie_a
		trazado[-1]=pie_b
		if pie_a.distance_to(a)>0.15:
			trazado.insert(0,a)
		if pie_b.distance_to(b)>0.15:
			trazado.append(b)

func camino(a: Vector2,b: Vector2) -> PackedVector2Array:
	if ultimo!=b or trazado.is_empty():
		_planificar(a,b)
	var distancia:=INF
	var proximo:=indice
	var proyeccion:=a
	for i in range(indice,mini(indice+6,trazado.size()-1)):
		var pie:=Geometry2D.get_closest_point_to_segment(a,trazado[i],trazado[i+1])
		var d:=a.distance_squared_to(pie)
		if d<=distancia:
			distancia=d
			proximo=i
			proyeccion=pie
	if distancia>144.0:
		_planificar(a,b)
		return trazado
	indice=proximo
	var tramo:=PackedVector2Array([a])
	if distancia>2.25:
		tramo.append(proyeccion)
	tramo.append_array(trazado.slice(indice+1))
	return tramo
