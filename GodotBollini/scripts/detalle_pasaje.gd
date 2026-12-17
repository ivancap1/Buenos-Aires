extends RefCounted
## El pasaje usa sus propias cotas, geometría original y muestras de luz de 25 cm.
const DIR := "res://datos/pasaje/"
var _piso := ShaderMaterial.new()

func _mapa(nombre: String, lado: int) -> ImageTexture:
	var bytes := FileAccess.get_file_as_bytes(DIR+nombre+".bin")
	assert(bytes.size()==4*lado*lado)
	var imagen := Image.create_from_data(lado,lado,false,Image.FORMAT_RGBA8,bytes)
	return ImageTexture.create_from_image(imagen)

func preparar(juego, alumbrado) -> void:
	_piso.shader = load("res://scripts/pasaje.gdshader")
	_piso.set_shader_parameter("base",load("res://datos/suelo.webp"))
	_piso.set_shader_parameter("planta",_mapa("planta",576))
	_piso.set_shader_parameter("reflejos",_mapa("reflejos",288))
	_piso.set_shader_parameter("piedra",load(DIR+"adoquines.webp"))
	for nombre in ["baldosa","calle","pasto","sendero"]:
		_piso.set_shader_parameter(nombre,load("res://datos/veredas/"+nombre+".webp"))
	var pasaje := juego.get_node("Pasaje") as Node3D
	pasaje.get_node("Veredas").material_override = _piso
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR+"luminarias.json"))
	var focos := []
	for l in datos.luces:
		var tam := clampf(float(l[4])*0.54,0.50,1.10)
		focos.append([Vector3(l[0],l[1],l[2]),l[3],tam,bool(l[6])])
	alumbrado.halos(pasaje,focos,false)

func iluminar(noche: float, lluvia: float) -> void:
	_piso.set_shader_parameter("noche",noche)
	_piso.set_shader_parameter("lluvia",lluvia)
