extends SceneTree
## Recorre la ciudad completa sin necesitar una cámara ni el editor.
## El origen de la base coincide con el que usa alumbrado.gd en cada sector.
const RADIO := 1664
const ANCHO := RADIO * 2
const ESPERADOS := 1157
const RETIRO := 0.40
const CORDON := 0.18
const PIE := 0.155
const DAMA := Vector2(12.5,-4.3)
var campo: PackedByteArray
var edificios: PackedByteArray

# Mismo filtrado lineal del canal rojo que en ciudad_suelo.gdshader.
# El desplazamiento de medio texel ubica las muestras en metros enteros.
func distancia(p: Vector2) -> float:
	var x := floori(p.x)
	var z := floori(p.y)
	var t := p.x-x
	var a := 2*((z+RADIO)*ANCHO+x+RADIO)
	var b := a+2*ANCHO
	var arriba := lerpf(campo[a],campo[a+2],t)
	var abajo := lerpf(campo[b],campo[b+2],t)
	return (lerpf(arriba,abajo,p.y-z)-128.0)*0.04

func ocupado(p: Vector2) -> bool:
	var n := roundi((p.y+RADIO)*2)*ANCHO*2 + roundi((p.x+RADIO)*2)
	return (edificios[n>>3] & (1<<(n&7))) != 0

func _initialize() -> void:
	var bruto := FileAccess.get_file_as_bytes("res://datos/veredas/cordones.bin")
	campo = bruto.decompress(ANCHO*ANCHO*2,FileAccess.COMPRESSION_DEFLATE)
	var f := FileAccess.open("res://datos/ciudad/barrio.bin",FileAccess.READ)
	if not f or campo.size()!=ANCHO*ANCHO*2:
		push_error("Faltan los datos de la ciudad o el mapa de cordones.")
		quit(1)
		return
	var tiendas := f.get_32()
	f.seek(4+8*tiendas)
	var largo := f.get_32()
	var tam := f.get_32()
	edificios = f.get_buffer(tam).decompress(largo,FileAccess.COMPRESSION_DEFLATE)
	if edificios.size()!=ANCHO*ANCHO/2:
		push_error("La planta de los edificios está incompleta.")
		quit(1)
		return
	var base := PackedVector2Array()
	for j in 32:
		base.append(Vector2.from_angle(TAU*j/32.0)*PIE)
	var total := 0
	var asfalto := 0
	var cerca := 0
	var toca := 0
	var construccion := 0
	var vuelos := 0
	var fuera := 0
	var minimo := INF
	var mas_proximo := INF
	var conflicto := Vector2.ZERO
	for _sector in f.get_32():
		var cab := f.get_buffer(16)
		var origen := Vector2(cab.decode_s16(0),cab.decode_s16(2))*64.0
		var cantidad := cab.decode_u32(8)
		var datos := f.get_buffer(cab.decode_u32(12)).decompress(cantidad*14,FileAccess.COMPRESSION_DEFLATE)
		if datos.size()!=cantidad*14:
			push_error("Sector incompleto en %s" % origen)
			quit(1)
			return
		for i in cantidad:
			var t := 14*i
			if datos[t+12]!=37 and datos[t+12]!=38:
				continue
			var a := Vector2(datos.decode_s16(t),datos.decode_s16(t+2))*0.01
			var b := Vector2(datos.decode_s16(t+4),datos.decode_s16(t+6))*0.01
			var p := origen+(a+b)*0.5
			# El extremo del brazo debe quedar sobre la calzada. Los postes
			# cortos llevan ambas ópticas junto a la columna, sin voladizo.
			var tipo := maxi(0,datos[t+13]%5-2)
			if datos.decode_u16(t+8)!=370 and tipo>0:
				var extremo := p-(b-a).normalized()*(3.24 if tipo==1 else 2.67)
				vuelos += 1
				if distancia(extremo)>-0.20:
					fuera += 1
			var centro := distancia(p)
			var borde := centro
			for delta in base:
				borde = minf(borde,distancia(p+delta))
			var pared := ocupado(p)
			total += 1
			minimo = minf(minimo,centro)
			if centro<0.0: asfalto += 1
			if centro<RETIRO: cerca += 1
			if borde<=CORDON: toca += 1
			if pared: construccion += 1
			if centro<RETIRO or borde<=CORDON or pared:
				var d := p.distance_to(DAMA)
				if d<mas_proximo:
					mas_proximo = d
					conflicto = p
	f.close()
	print("Postes revisados %d · sobre asfalto %d · retiro insuficiente %d · bases que invaden el cordón o la calzada %d · sobre edificios %d" % [total,asfalto,cerca,toca,construccion])
	if mas_proximo<INF:
		push_error("El conflicto más cercano a La Dama está a %.1f m en X %.2f, Z %.2f." % [mas_proximo,conflicto.x,conflicto.y])
	if total!=ESPERADOS:
		push_error("Se esperaban %d postes y se encontraron %d." % [ESPERADOS,total])
	print("Brazos elevados %d · cabezales fuera de calzada %d" % [vuelos,fuera])
	if mas_proximo<INF or total!=ESPERADOS or fuera>0 or vuelos==0:
		quit(1)
		return
	print("OK · retiro mínimo de los centros %.3f m" % minimo)
	quit()
