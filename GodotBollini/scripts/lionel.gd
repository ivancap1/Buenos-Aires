extends Node3D
## Conserva los atlas de la barra. Los vértices del cuerpo vuelven a su
## posición neutral una vez al cargar. La placa resuelve los gestos.
const GESTO := preload("res://datos/lionel/gesto.gdshader")
var _juego
var _materiales: Array[ShaderMaterial] = []
var _tiempo := 0.0
var _alzar := 0.0
var _dialogo := false
var _voz := 0.0
var _caras := 0

func preparar(juego) -> void:
	_juego = juego
	var salon := juego.get_node("LaDama/Salon") as MeshInstance3D
	var datos := FileAccess.open_compressed("res://datos/lionel/postura.bin", FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if datos == null or datos.get_32() != salon.mesh.get_surface_count():
		push_warning("No se pudieron leer los pesos de Lionel. Se conserva la pose inicial.")
		return
	var malla := ArrayMesh.new()
	for n in salon.mesh.get_surface_count():
		var origen := salon.mesh.surface_get_arrays(n)
		var mat := salon.mesh.surface_get_material(n) as ShaderMaterial
		var vertices: PackedVector3Array = origen[Mesh.ARRAY_VERTEX]
		if datos.get_32() != vertices.size():
			push_error("La sala cambió de geometría. Volvé a generar los pesos del cantinero.")
			return
		var cantidad := datos.get_32()
		if cantidad > 0:
			var registro := datos.get_buffer(cantidad * 4).to_float32_array()
			assert(registro.size() == cantidad and cantidad%33 == 0)
			var info := PackedFloat32Array()
			info.resize(vertices.size()*4)
			var grupos := PackedVector2Array()
			grupos.resize(vertices.size())
			for i in range(0,cantidad,33):
				var cara := int(registro[i])
				for q in 4:
					var v := cara+q
					var p := i+1+8*q
					vertices[v] = Vector3(registro[p],registro[p+1],registro[p+2])
					grupos[v] = Vector2(registro[p+3],0.0)
					for w in 4:
						info[4*v+w] = registro[p+4+w]
				_caras += 1
			origen[Mesh.ARRAY_VERTEX] = vertices
			origen[Mesh.ARRAY_TEX_UV2] = grupos
			origen[Mesh.ARRAY_CUSTOM0] = info
			var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
			malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, origen, [], {}, flags)
			var animado := ShaderMaterial.new()
			animado.shader = GESTO
			animado.set_shader_parameter("atlas", mat.get_shader_parameter("atlas"))
			_materiales.append(animado)
			mat = animado
		else:
			malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, origen)
		malla.surface_set_material(n,mat)
	datos.close()
	salon.mesh = malla
	_aplicar()

func hablar(valor: bool) -> void:
	_dialogo = valor
	if not valor:
		_voz = 0.0

func frase(segundos: float) -> void:
	_voz = maxf(0.0, segundos)

func _process(dt: float) -> void:
	if _juego == null or not _juego.dentro:
		return
	if not _dialogo and not _juego.libre():
		return
	_tiempo += dt
	_alzar = move_toward(_alzar, 1.0 if _dialogo else 0.0, dt*(1.32 if _dialogo else 1.65))
	_voz = maxf(0.0,_voz-dt)
	_aplicar()

func _aplicar() -> void:
	var t := _tiempo
	var arriba := smoothstep(0.0,1.0,_alzar)
	var abajo := 1.0-arriba
	var aire := sin(t*2.53+0.31*sin(t*0.81))
	var pulso := sin(t*4.2)+0.21*sin(t*6.03)
	var postura := Vector4(
		0.855*abajo - 0.07*arriba + 0.014*aire + 0.024*arriba*pulso,
		-0.12*abajo - 0.064*arriba + 0.027*sin(t*1.61) + 0.025*arriba*sin(t*2.7),
		0.043*abajo + 0.004*aire + 0.004*pulso*arriba,
		0.003*aire)
	var boca := maxf(0.0,0.46+0.33*sin(t*28.0)+0.16*sin(t*42.0))*smoothstep(0.0,0.13,_voz)
	var expresion := Vector3(
		0.005*(1.0+sin(t*4.07))*arriba + 0.003*boca,
		clampf((sin(t*1.87+0.5*sin(t*1.71))-0.98)*48.0,0.0,1.0),
		boca)
	var ciclo := fmod(t,3.7)
	var vuelta := clampf((ciclo-3.09)/0.61,0.0,1.0)
	var levantar := sin(vuelta*PI)
	var linea := minf(1.0,ciclo/3.09)-smoothstep(0.0,1.0,vuelta)
	var escritura := Vector3(
		-0.017 + abajo*(0.004*sin(t*30.0)+0.0019*cos(t*18.5)+0.006*levantar)-0.013*arriba,
		abajo*(0.0004+0.014*levantar+0.0019*pow(maxf(0.0,sin(t*8.76)),8.0))+arriba*(0.033+0.004*pulso),
		abajo*(0.072*linea-0.056+0.0045*sin(t*20.0))+0.01*arriba)
	for mat in _materiales:
		mat.set_shader_parameter("postura",postura)
		mat.set_shader_parameter("expresion",expresion)
		mat.set_shader_parameter("escritura",escritura)
