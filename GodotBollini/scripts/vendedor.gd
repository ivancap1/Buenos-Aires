extends Node
## Contraplano de la v32. Se comparte entre sucursales y sólo se dibuja
## mientras se conversa. La cámara del recorrido mantiene su posición.
const CAPA := 1 << 18
const GESTOS := preload("res://datos/vendedor/gesto.gdshader")
var _juego
var _camara := Camera3D.new()
var _local := MeshInstance3D.new()
var _material := ShaderMaterial.new()
var _tiempo := 0.0
var _abertura := 0.0
var _activo := false

func preparar(juego) -> void:
	_juego = juego
	var datos := FileAccess.open("res://datos/vendedor/vendedor.bin",FileAccess.READ)
	if not datos or datos.get_length() % 240 != 0:
		push_error("Error al abrir el modelo del kiosco")
		return
	var n := datos.get_length()/60
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = datos.get_buffer(n*12).to_vector3_array()
	a[Mesh.ARRAY_TEX_UV] = datos.get_buffer(n*8).to_vector2_array()
	a[Mesh.ARRAY_COLOR] = datos.get_buffer(n*16).to_color_array()
	a[Mesh.ARRAY_CUSTOM0] = datos.get_buffer(n*16).to_float32_array()
	a[Mesh.ARRAY_TEX_UV2] = datos.get_buffer(n*8).to_vector2_array()
	datos.close()
	var indices := PackedInt32Array()
	for j in range(0,n,4):
		indices.append_array(PackedInt32Array([j,j+1,j+2,j,j+2,j+3]))
	a[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_material.shader = GESTOS
	_material.set_shader_parameter("atlas",load("res://datos/vendedor/mostrador.webp"))
	m.surface_set_material(0,_material)
	_local.mesh = m
	_local.layers = CAPA
	_local.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_local.visible = false
	add_child(_local)
	_camara.cull_mask = CAPA
	_camara.near = 0.045
	_camara.far = 6.0
	_camara.fov = 38.0
	_camara.position = Vector3(-1.59,1.595,0.0)
	_camara.rotation = Vector3(-0.106,-PI*0.5,0.0)
	add_child(_camara)
	_camara.current = false

func _process(dt: float) -> void:
	if _juego == null or not _local.mesh:
		return
	var charla = _juego.charlas
	var verlo: bool = charla.modo == "kiosco" and not _juego.telefono.abierto
	if _activo != verlo:
		_activo = verlo
		_local.visible = _activo
		if _activo:
			_camara.current = true
			_tiempo = 0.0
		elif _camara.current:
			_juego.ojos.current = true
	if not _activo:
		return
	_tiempo += dt
	var t := _tiempo
	var hablando: bool = charla.espera > 0.0 and charla.nombre.text == charla.KIOSCO
	var voz: float = charla.voz.get_playback_position() if charla.voz.playing else t
	var silaba := clampf(0.48+0.34*sin(voz*32.6)+0.23*sin(voz*17.5)+0.095*cos(voz*62.0),0.0,1.0)
	_abertura = move_toward(_abertura,silaba if hablando else 0.0,dt*17.0)
	var labio := _abertura*(0.0021+0.0036*sin(t*8.9))
	var ceja := 0.0013*sin(t*2.13)+_abertura*(0.002+0.0018*sin(t*4.15))
	var ojo := clampf((sin(t*1.9+0.31*sin(t*0.95))-0.978)/0.022,0.0,1.0)
	var giro := 0.033*sin(t*1.61)+0.016*sin(t*3.07)
	var saludo := 0.018*sin(t*2.82)+_abertura*0.022*sin(t*6.45)
	_material.set_shader_parameter("boca",Vector4(_abertura,labio,ceja,ojo))
	_material.set_shader_parameter("cabeza",Vector3(saludo,giro,0.0017*sin(t*2.35)))
