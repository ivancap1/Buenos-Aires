extends RefCounted
const ACTUAL := "user://bollini.json"
const COPIA := "user://respaldo.json"
const NUEVA := "user://guardando.tmp"

static func leer() -> Dictionary:
	for archivo in [ACTUAL,COPIA]:
		if not FileAccess.file_exists(archivo):
			continue
		var v = JSON.parse_string(FileAccess.get_file_as_string(archivo))
		if not v is Dictionary or v.get("version") != 2: continue
		if not v.get("pos") is Array or v.pos.size() != 5: continue
		if not v.get("dentro") is bool or not v.get("urbano") is bool: continue
		var valida := true
		for n in v.pos:
			if not (n is float or n is int) or not is_finite(n) or absf(n)>1700: valida = false
		for campo in ["reloj","piano","cuenta","mapa"]:
			if not v.get(campo) is Dictionary: valida = false
		if valida: return v
	return {}

static func grabar(juego) -> bool:
	var pj: CharacterBody3D = juego.jugador
	var p := pj.position
	var valores := {"version":2,"dentro":juego.dentro,"urbano":juego.urbano,
		"pos":[p.x,p.y,p.z,pj.rotation.y,juego.ojos.rotation.x],
		"reloj":juego.ambiente.guardar(),"cuenta":juego.charlas.guardar(),
		"piano":juego.pianista.guardar(),"mapa":juego.telefono.guardar(),
		"fecha":Time.get_datetime_string_from_system(false,true)}
	var f := FileAccess.open(NUEVA, FileAccess.WRITE)
	if not f: return false
	f.store_string(JSON.stringify(valores))
	f.flush()
	var ok := f.get_error()==OK
	f.close()
	if not ok: return false
	var dir := DirAccess.open("user://")
	if dir == null: return false
	if dir.file_exists("bollini.json") and JSON.parse_string(FileAccess.get_file_as_string(ACTUAL)) is Dictionary:
		if dir.file_exists("respaldo.json"): dir.remove("respaldo.json")
		if dir.rename("bollini.json","respaldo.json") != OK: return false
	elif dir.file_exists("bollini.json"):
		dir.remove("bollini.json")
	return dir.rename("guardando.tmp","bollini.json")==OK

static func restaurar(juego, datos:Dictionary) -> void:
	if datos.is_empty(): return
	var p: Array = datos.pos
	if datos.dentro:
		var loc: Array = [p[0],p[2],-p[3],p[4]] if juego.jugador._paso_libre(p[0],p[2]) else juego.sala.inicio
		juego._ubicar(true,loc)
	elif datos.urbano:
		juego._ciudad(Vector3(p[0],0,p[2]),p[3],p[4])
	elif maxf(absf(p[0]),absf(p[2])) < 58.0:
		juego._detalle(Vector3(p[0],0,p[2]),p[3],p[4])
	juego.ambiente.restaurar(datos.reloj)
	juego.charlas.restaurar(datos.cuenta)
	juego.pianista.restaurar(datos.piano)
	juego.telefono.restaurar(datos.mapa)

# El navegador y el juego de escritorio usan orígenes y signos de giro diferentes.
# Importación local y explícita. Ninguna lectura del perfil del navegador.
static func _numero(n, minimo: float, maximo: float) -> bool:
	return (n is int or n is float) and is_finite(n) and n >= minimo and n <= maximo

static func desde_web(texto: String) -> Dictionary:
	if texto.length()>16384: return {}
	var json := JSON.new()
	if json.parse(texto.strip_edges()) != OK: return {}
	var v = json.data
	if not v is Dictionary or v.get("version") != 1 or not v.get("dentro") is bool: return {}
	if not v.get("camara") is Dictionary or not v.get("clima") is Dictionary: return {}
	var c: Dictionary = v.camara
	if not _numero(c.get("x"),-4.0,5538.0) or not _numero(c.get("z"),-20,4594): return {}
	if not _numero(c.get("yaw"),-3.142,3.142) or not _numero(c.get("pitch"),-1.28,1.26): return {}
	var reloj: Dictionary = v.clima.duplicate()
	if not _numero(v.get("minutos"),0,1440) or not _numero(reloj.get("agua"),0,1): return {}
	if not _numero(reloj.get("indice"),0,9) or not _numero(reloj.get("hoy"),1,1000000): return {}
	if not reloj.get("modo") in ["auto","lluvia","seco"]: return {}
	reloj.minutos = v.minutos
	reloj.ritmo = 8 if v.get("ritmo")==8 else 2
	var cuenta = v.get("bar",{})
	var piano = v.get("recital",{})
	if not cuenta is Dictionary or not piano is Dictionary: return {}
	for n in ["plata","puchos","pitadas","lavados","barrido"]:
		if not _numero(cuenta.get(n,0),0,999999999): return {}
	if not cuenta.get("trabajo") in [null,"lavar","barrer"]: return {}
	if not piano.get("etapa","primera") in ["primera","ida","barra","vuelta","segunda","final"]: return {}
	for n in ["t","minutos","total"]:
		if not _numero(piano.get(n,0),0,10000000000): return {}
	var x := float(c.x)
	var z := float(c.z)
	var lejano := false
	var aviso := ""
	if not v.dentro:
		x -= 2451.0
		z -= 1867.0
		if Vector2(x-12.5,z+4.3).length()>1498.0:
			x=0.265
			z=0.264
			aviso="Fuera de zona. Vas a empezar en el pasaje."
		lejano = maxf(absf(x),absf(z))>55.8
	return {"version":2,"dentro":v.dentro,"urbano":lejano,"pos":[x,0.0,z,-c.yaw,c.pitch],
		"reloj":reloj,"cuenta":cuenta,"mapa":{},"piano":piano,"importada":true,"aviso":aviso}
