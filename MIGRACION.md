# Vivir su vida (Buenos Aires) · Godot 4.8

**Para jugar**, extraé todo el ZIP. Importá `GodotBollini/project.godot` desde Godot 4.8 estándar y apretá F5. La guía de controles, prueba de rendimiento, exportación e importación de partidas está en `GodotBollini/LEEME.md`.

## Versión 0.4

Se reemplazaron las caras planas de kioscos, baldíos y equipos viales por mallas. En las 942 sucursales se comparte el modelo del vendedor de Bollini. El cuerpo y la cara se animan en el material de la calle. Durante el diálogo se conserva la cámara de la barra del kiosco. Las 14 obras conservan la colisión de los cortes y los 15 baldíos usan cercos con perfiles, chapa y afiches.

La reconstrucción recorta las parcelas contra los carriles, da continuidad a las medianeras y calcula cubiertas trianguladas. Se añadieron 496 lotes de relleno y 78 esquinas inspiradas en las cuatro referencias, repartidas según el frente disponible. El generador excluye zonas verdes, vías, solares y accesos reservados. El mapa generado mantiene la unidad en metros, la proyección y la distancia al cordón usadas por la versión anterior.

La trama está resuelta por sectores. En las manzanas exteriores se distinguen la envolvente del edificio, las puertas, las ménsulas y los balcones, los locales y el techo. El tránsito sigue en planta baja. Las plantas altas son exteriores decorativos. Al cruzar entre el pasaje detallado y la malla barrial todavía puede notarse el cambio de nivel de detalle.

## Versión 0.3.1

El generador de la ciudad invoca a veredas.py y semaforos.py para ubicar las bases sobre el mismo campo de distancias que usa el piso. Se conservan las fases y los ejes de los 1.157 semáforos. La búsqueda contempla la anchura del cordón, la base del poste, los vados, las sendas, las parcelas, las obras, los kioscos y el arbolado. Los cuatro registros del poste se trasladan juntos al sector de destino. Los postes de 3,70 m usan el modelo sin brazo.

La corrección se calcula al construir el mapa. Durante la partida solo se leen los anclajes resueltos. La prueba semaforos.gd recorre todos los sectores y comprueba tanto el perímetro de la base como la proyección del cabezal alto.

## Versión 0.3

Se mantiene el formato de guardado de la 0.2. El proyecto se importa directamente desde GodotBollini. Vistas contiene material de diagnóstico generado por separado. Esa carpeta queda fuera del ejecutable.

### Cambios gráficos

- El pasaje conserva el relieve y las coordenadas de la web v32. Cada 4,6 m se muestrea el adoquinado de 1.536 px y cada 6,4 m los materiales de 1.024 px. Una segunda escala conserva el color y la sombra a distancia. Los 39 adoquines salientes comparten el material del suelo.
- Se recuperan los paños y se reconstruyen 46 prendas en la malla central. Los modelos del barrio se reparten en nueve variantes, con macetas, ménsulas, rejas y telas. Las hojas y los dobladillos se mueven con el viento.
- Se agregan tres tipos de faroles, tres tipos de semáforo, luces peatonales y ocho modelos de arbolado con distintas variantes de tierra. Los 21 canteros de la zona detallada reciben brotes, hojarasca y cascotes.
- El resto del barrio incorpora 399 vados, 3.430 roturas y 1.646 baches. Las colisiones exteriores siguen siendo planas. Los elementos pequeños son visuales.
- Las manos y el celular se dibujan por capas con filtrado y niveles de detalle. El paño sigue la trayectoria sobre el cristal. El gesto del cigarrillo combina nueve recursos, con duración de dos segundos y cuatro pitadas por unidad.

### Organización

Pasaje Bollini y La Dama se apoyan en mallas nativas generadas desde la web v32. El radio de 1.500 m se divide en sectores de 64 m. En el sector central se usa el relieve real del juego y en el resto de la ciudad se usan contornos simplificados y detalles por sector. Al cruzar de una zona a la otra, las colisiones se sustituyen y la posición se ajusta al punto transitable más próximo. El juego mantiene hasta 25 sectores ampliados cargados en simultáneo.

| Componente | Código de Godot |
|---|---|
| Inicio, pausa y progreso | inicio.gd, barrio.gd, partida.gd |
| Cubiertas y esquinas | manzanas.gd, esquinas.gd y cubierta.gdshader |
| Accesos, vidrieras y carteles | portales.gd, kioscos.gd y baldios.gd |
| Retroexcavadora y vallas | obras.gd y obra_vial.gdshader |
| Jugador y exterior ampliado | caminante.gd, ciudad.gd y sus sombreadores |
| Materiales del pasaje y veredas | detalle_pasaje.gd, veredas.gd, pasaje.gdshader y ciudad_suelo.gdshader |
| Mobiliario, balcones y canteros | alumbrado.gd, balcones.gd y arbolado.gd |
| Animación en primera persona | agarre.gd y pitada.gd |
| Reloj, lluvia, cielo y sonido | ambiente.gd |
| Interacciones, apuestas y trabajos | charlas.gd y trabajos.gd |
| Gestos de Lionel y del vendedor | lionel.gd y vendedor.gd |
| Piano y recorrido a la barra | pianista.gd |
| Álbum y artículos del zaguán | archivo.gd |
| Celular, mapas y navegación | telefono.gd, mapa_pantalla.gd, mapa_recorrido.gd y mapa_veredas.gd |

Los dos modos de navegación combinan las celdas transitables del pasaje y la red peatonal de la ciudad. El buscador tiene 2.067 referencias de calles, lugares, kioscos, terrenos y obras. Las direcciones de calle llevan al tramo que contiene la altura solicitada. La dirección del frente individual puede variar. Si no hay una ruta conectada, se indica el rumbo en línea recta.

## Validación

Se probaron la carga del menú, la posición del jugador, el cruce de sectores, el viaje rápido, el kiosco, el archivo, las conversaciones, el fernet, el guardado y la restauración. Godot ejecutó las pruebas sin ventana en Linux. Hay que comprobar el aspecto y el rendimiento de la versión de escritorio en la placa del jugador. El perfil de Windows está incluido. Para compilarlo hay que instalar las plantillas de exportación correspondientes.

Desde la carpeta GodotBollini con Godot 4.8 disponible en el PATH se pueden ejecutar estas pruebas después de la primera importación.

```shell
godot --headless --script res://pruebas/recorrido.gd
godot --headless --script res://pruebas/integracion.gd
godot --headless --script res://pruebas/detalle.gd
godot --headless --script res://pruebas/semaforos.gd
godot --headless --script res://pruebas/urbanismo.gd
```

El modo sin ventana omite el autoguardado. El controlador local que se usa al jugar sí guarda las partidas. Las cifras de rendimiento solo se miden desde una partida en una ventana normal con la tecla B.

## Trabajo en equipo

Suban el proyecto editable con las carpetas de recursos y scripts. Conserven los archivos .uid, .import, .webp, .bin, .res y .json. El archivo .gitignore excluye la caché y los ejecutables. Pueden trabajar por separado en los personajes y en los sectores de ciudad. Los cambios al generador web no actualizan por sí solos la versión de Godot.

## Regenerar las mallas desde el código web

La carpeta del proyecto de Godot ya tiene los modelos generados. Estos comandos son para actualizar el sector a partir del repositorio web. Trabajá sobre una copia independiente. El código de origen de referencia es la versión 32, revisión `26d9ceec354176b42dd4b67fd1628d0422c980da`. El ZIP no necesita incluir el sitio original para jugarse.

Para el generador de ciudad se necesitan Python 3 con NumPy, SciPy y Pillow, además de GEOS con su biblioteca C disponible en el sistema. Estas herramientas solo se usan para regenerar datos. Para los demás scripts, usá Node 20 o posterior y el paquete `@napi-rs/canvas` 0.1.100 disponible para los scripts de `puente`. La conversión se probó en Linux. Con la terminal en la raíz del juego web, indicá la ruta absoluta de la carpeta que contiene `puente` y `GodotBollini`.

```bash
set -e
BASE="/ruta/a/la/carpeta/extraida"
node "$BASE/puente/barrio.cjs" "$BASE/GodotBollini/datos"
node "$BASE/puente/sala.cjs" "$BASE/GodotBollini/datos" "$PWD/dist"
node "$BASE/puente/lionel.cjs" "$BASE/intermedio/lionel.raw" "$PWD/dist"
node "$BASE/puente/vendedor.cjs" "$BASE/GodotBollini/datos/vendedor" "$PWD/dist"
node "$BASE/puente/direcciones.cjs" "$PWD/dist"
node "$BASE/puente/pavimento.cjs" "$BASE/intermedio/pavimento"
node "$BASE/puente/pasaje.cjs" "$BASE/intermedio/pavimento" "$BASE/GodotBollini/datos/pasaje"
node "$BASE/puente/arbolado.cjs" "$BASE/GodotBollini/datos/arbolado"
for modulo in veredas alumbrado balcones pitada agarre baldios esquinas obras portales
do
  node "$BASE/puente/$modulo.cjs" "$PWD/dist"
done
python3 "$BASE/puente/ciudad.py" "$PWD/dist"
python3 "$BASE/puente/validar.py"
godot --headless --path "$BASE/GodotBollini" --import
godot --headless --path "$BASE/GodotBollini" --script "$BASE/puente/construir.gd" -- "$BASE/intermedio"
godot --headless --path "$BASE/GodotBollini" --script "$BASE/puente/pesos.gd" -- "$BASE/intermedio/lionel.raw"
godot --headless --path "$BASE/GodotBollini" --fixed-fps 60 --quit-after 550 --script res://pruebas/recorrido.gd
```

`barrio.cjs` llama al generador de calles de la v32, con un sector centrado en el inicio de la partida. `sala.cjs` prepara el salón. `caras.cjs` agrupa texturas en atlas y convierte las posiciones a coordenadas locales. `suelo.cjs` muestrea el pavimento y los obstáculos. `construir.gd` transforma los archivos intermedios en tres recursos ArrayMesh para Godot.

El origen exterior es la terna escrita en `datos/calle.json`. La posición Godot se obtiene restando ese origen a la posición del mundo. El eje Y apunta hacia arriba. En la web un giro positivo apunta a la derecha, por lo que la rotación Y de Godot usa el signo opuesto. Las vistas exteriores ya tienen esta conversión. El interior conserva coordenadas propias.

El conversor se usa sobre una copia ya poblada. Mantiene los recursos de teléfono, navegación, archivo, sonido, portada y digitación que vienen con esta entrega. Si cambian las calles de origen, revisen también la red peatonal y los atlas del teléfono.


La ejecución de ciudad.py vuelve a generar los tramos, los cordones y los semáforos. Después invoca a manzanas.py, balcones.py, portales.py y patina.py en orden. El control validar.py comprueba las aberturas de los locales y toma muestras a un máximo de 34 centímetros de distancia a lo largo de las paredes de la zona jugable. urbanismo.gd comprueba la carga de cada sector, la orientación de los kioscos y una compra fuera de Bollini. Los controles automáticos no equivalen a una inspección visual individual de cada dirección.
