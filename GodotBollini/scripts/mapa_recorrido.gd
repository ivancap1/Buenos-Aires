extends RefCounted
# El centro de cada casilla se valida con el mismo contorno que usa el jugador.
var malla := AStarGrid2D.new()
var paso := 0.5
var origen := Vector2(-57.75,-57.75)
var tam := Vector2i(232,232)

func preparar(interior: bool) -> void:
	var mascara := FileAccess.get_file_as_bytes("res://datos/interior.bin" if interior else "res://datos/limites.bin")
	if interior:
		paso = 0.075
		origen = Vector2(-2.9625, -19.9625)
		tam = Vector2i(146,266)
	malla.region = Rect2i(Vector2i.ZERO,tam)
	malla.cell_size = Vector2.ONE * paso
	malla.offset = origen
	malla.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	malla.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	malla.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	malla.update()
	for j in tam.y:
		var k := (j*3+1)*440+1 if interior else (j*2+56)*576+56
		for i in tam.x:
			if mascara[k] or (not interior and (mascara[k+1] or mascara[k+576] or mascara[k+577])):
				malla.set_point_solid(Vector2i(i,j))
			k += 3 if interior else 2
	if not interior:
		var obstaculos: Array = JSON.parse_string(FileAccess.get_file_as_string("res://datos/obstaculos.json"))
		for obst in obstaculos:
			var p := Vector2(obst[0],obst[1])
			var r := float(obst[2])+0.32
			var d := ceili(r/paso)
			var centro := celda(p)
			for j in range(-d,d+1):
				for i in range(-d,d+1):
					var q := centro + Vector2i(i,j)
					if malla.is_in_boundsv(q) and p.distance_to(malla.get_point_position(q)) < r:
						malla.set_point_solid(q)

func celda(p: Vector2) -> Vector2i:
	return Vector2i(((p-origen)/paso).round())

func libre(p: Vector2) -> Vector2i:
	var q := celda(p)
	if malla.is_in_boundsv(q) and not malla.is_point_solid(q):
		return q
	for r in range(1,15):
		for i in range(-r,r+1):
			for n in [Vector2i(i,r),Vector2i(i,-r),Vector2i(-r,i),Vector2i(r,i)]:
				var t: Vector2i = q+n
				if malla.is_in_boundsv(t) and not malla.is_point_solid(t):
					return t
	return Vector2i(-1,-1)

func calcular(a: Vector2,b: Vector2) -> PackedVector2Array:
	var desde := libre(a)
	var hasta := libre(b)
	if desde.x < 0 or hasta.x < 0:
		return PackedVector2Array()
	var camino := malla.get_point_path(desde,hasta)
	if camino.size()<2:
		return camino
	var puntos := PackedVector2Array([camino[0]])
	for i in range(1,camino.size()-1):
		if not (camino[i]-camino[i-1]).is_equal_approx(camino[i+1]-camino[i]):
			puntos.append(camino[i])
	puntos.append(camino[-1])
	return puntos
