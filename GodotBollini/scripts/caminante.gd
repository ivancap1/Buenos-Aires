extends CharacterBody3D
## Control en primera persona. La cámara acompaña la altura real de la vereda.
signal volver

const OJOS := 1.63
const GRAVEDAD := 12.5
const SALTO := 3.5
const SENSIBILIDAD := 0.0022
const LIMITE := 58.0
const ANCHO := 576
const PASO := 0.25
const SALA_X := 440
const SALA_Z := 800
const PASO_SALA := 0.025

@onready var camara: Camera3D = $Camara
var _calle := true
var _muros := StaticBody3D.new()
var _sala := PackedByteArray()
var _carrera := false
var _salto_pedido := 0.0
var _apoyo := 0.0
var _activo := false
var usando_celu := false


func _ready() -> void:
	floor_snap_length = 0.22
	floor_max_angle = deg_to_rad(49.0)
	floor_constant_speed = true
	floor_stop_on_slope = true
	_muros.name = "ContornoCalle"
	_muros.top_level = true
	_muros.collision_mask = 0
	add_child(_muros)
	_muros.global_transform = Transform3D.IDENTITY
	_construir_calle()
	if FileAccess.file_exists("res://datos/interior.bin"):
		_sala = FileAccess.get_file_as_bytes("res://datos/interior.bin")
	get_window().focus_exited.connect(_liberar)
	if get_window().has_focus():
		_capturar()


func ubicar(posicion: Vector3, yaw: float, pitch: float) -> void:
	position = posicion
	rotation = Vector3(0.0, yaw, 0.0)
	var ojos := get_node("Camara") as Camera3D
	ojos.position.y = OJOS
	ojos.rotation = Vector3(clampf(pitch, -1.28, 1.26), 0.0, 0.0)
	velocity = Vector3.ZERO
	_salto_pedido = 0.0
	_apoyo = 0.0
	_carrera = false
	if is_inside_tree():
		reset_physics_interpolation()


func activar_exterior(valor: bool) -> void:
	_calle = valor
	_muros.collision_layer = 1 if valor else 0


func _liberar() -> void:
	_activo = false
	_salto_pedido = 0.0
	_carrera = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _capturar() -> void:
	_activo = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(evento: InputEvent) -> void:
	if not get_window().has_focus():
		return
	if not usando_celu and evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		_capturar()
	elif evento is InputEventMouseMotion and _activo and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var delta_raton: Vector2 = evento.screen_relative * SENSIBILIDAD
		rotation.y = wrapf(rotation.y - delta_raton.x, -PI, PI)
		camara.rotation.x = clampf(camara.rotation.x - delta_raton.y, -1.28, 1.26)
	elif evento is InputEventKey and evento.pressed and not evento.echo:
		match evento.keycode:
			KEY_ESCAPE: pass
			KEY_R: pass
			KEY_C:
				if _activo:
					_carrera = not _carrera
			KEY_SPACE:
				if _activo:
					_salto_pedido = 0.12


func _movimiento() -> Vector3:
	if not _activo or (Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not usando_celu):
		return Vector3.ZERO
	var ix := int(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
	ix -= int(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var iz := int(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	iz -= int(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	var corre := _carrera or Input.is_key_pressed(KEY_SHIFT)
	var rapidez := (7.25 if corre else 2.25) if _calle else (3.2 if corre else 1.57)
	# Usar el giro actual en cada paso, incluso en diagonal y en el aire.
	return basis * Vector3(ix, 0.0, iz).normalized() * rapidez


func _physics_process(dt: float) -> void:
	var suelo := is_on_floor()
	_apoyo = 0.085 if suelo else maxf(_apoyo - dt, 0.0)
	var destino := _movimiento()
	var rapidez := Vector2(velocity.x, velocity.z)
	if not suelo and destino.is_zero_approx() and _activo:
		rapidez *= exp(-1.9 * dt)
	else:
		var aceleracion := 63.0 if suelo else 28.0
		rapidez = rapidez.move_toward(Vector2(destino.x, destino.z), aceleracion * dt)
	if not _calle:
		rapidez = _en_sala(Vector2(position.x, position.z), rapidez * dt) / dt
	velocity.x = rapidez.x
	velocity.z = rapidez.y
	if _salto_pedido > 0.0 and _apoyo > 0.0:
		velocity.y = SALTO
		_salto_pedido = 0.0
		_apoyo = 0.0
	else:
		velocity.y = -0.1 if suelo else maxf(velocity.y - GRAVEDAD * dt, -36.0)
	_salto_pedido = maxf(_salto_pedido - dt, 0.0)
	var previo := position.y
	move_and_slide()
	# Compensar cordones sin retrasar el salto ni la dirección de la vista.
	if suelo and is_on_floor():
		camara.position.y += clampf(previo - position.y, -0.18, 0.18)
	camara.position.y = lerpf(camara.position.y, OJOS, 1.0 - exp(-23.0 * dt))


func _paso_libre(x: float, z: float) -> bool:
	# El mapa interior ya incorpora el radio de paso del personaje.
	var i := floori((x + 3.0) / PASO_SALA)
	var j := floori((z + 20.0) / PASO_SALA)
	return i >= 0 and j >= 0 and i < SALA_X and j < SALA_Z and _sala[j * SALA_X + i] == 0


func _en_sala(origen: Vector2, avance: Vector2) -> Vector2:
	if _sala.size() != SALA_X * SALA_Z or avance.is_zero_approx():
		return Vector2.ZERO
	var pasos := maxi(1, ceili(avance.length() / (PASO_SALA * 0.8)))
	var tramo := avance / pasos
	var destino := origen
	for _i in pasos:
		if _paso_libre(destino.x + tramo.x, destino.y):
			destino.x += tramo.x
		if _paso_libre(destino.x, destino.y + tramo.y):
			destino.y += tramo.y
	return destino - origen


# Recortar la cuadrícula de la ciudad con el contorno de las celdas ocupadas.
# La física resuelve el deslizamiento por las ochavas y evita atravesarlas saltando.
const SEGMENTOS := [
	[], [0, 3], [1, 0], [1, 3], [2, 1], [0, 1, 2, 3], [2, 0], [2, 3],
	[3, 2], [0, 2], [3, 0, 1, 2], [1, 2], [3, 1], [0, 1], [3, 0], []
]
const BORDES := [Vector2(1, 0.5), Vector2(1.5, 1), Vector2(1, 1.5), Vector2(0.5, 1)]


func _pared(malla: PackedVector3Array, a: Vector2, b: Vector2) -> void:
	var pie_a := Vector3(a.x, -8.0, a.y)
	var pie_b := Vector3(b.x, -8.0, b.y)
	var alto := Vector3.UP * 16.0
	malla.append(pie_a)
	malla.append(pie_b)
	malla.append(pie_b + alto)
	malla.append(pie_a)
	malla.append(pie_b + alto)
	malla.append(pie_a + alto)


func _forma(forma: Shape3D, centro: Vector3) -> void:
	var nodo := CollisionShape3D.new()
	nodo.shape = forma
	nodo.position = centro
	_muros.add_child(nodo)


func _construir_calle() -> void:
	var mapa := FileAccess.get_file_as_bytes("res://datos/limites.bin")
	if mapa.size() != ANCHO * ANCHO:
		push_error("Faltan los límites del pasaje")
		return
	var malla := PackedVector3Array()
	var mitad := ANCHO >> 1
	var margen := ceili(LIMITE / PASO) + 1
	for j in range(mitad - margen, mitad + margen):
		var k := j * ANCHO + mitad - margen
		for i in range(mitad - margen, mitad + margen):
			var zona := mapa[k] | (mapa[k + 1] << 1) | (mapa[k + ANCHO + 1] << 2) | (mapa[k + ANCHO] << 3)
			k += 1
			if zona == 0 or zona == 15:
				continue
			var esquina := Vector2(i - mitad, j - mitad)
			var tramos: Array = SEGMENTOS[zona]
			for t in range(0, tramos.size(), 2):
				_pared(malla, (esquina + BORDES[tramos[t]]) * PASO, (esquina + BORDES[tramos[t + 1]]) * PASO)
	var borde := [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]
	for n in 4:
		_pared(malla, borde[n] * LIMITE, borde[(n + 1) % 4] * LIMITE)
	var paredes := ConcavePolygonShape3D.new()
	paredes.backface_collision = true
	paredes.set_faces(malla)
	_forma(paredes, Vector3.ZERO)
	var postes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://datos/obstaculos.json"))
	for p in postes:
		if absf(p[0]) < LIMITE + p[2] and absf(p[1]) < LIMITE + p[2]:
			var cilindro := CylinderShape3D.new()
			cilindro.height = 16.0
			cilindro.radius = maxf(0.01, p[2])
			_forma(cilindro, Vector3(p[0], 0.0, p[1]))
