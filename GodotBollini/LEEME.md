# Vivir su vida (Buenos Aires) · Versión 0.4

**Godot 4.8 · Proyecto para PC**  
El aguantadero S.A.

## Arranque

1. Extraé todo el ZIP en una carpeta local nueva. Guardá la versión anterior en otra carpeta.
2. Abrí [Godot 4.8 estándar para Windows](https://godotengine.org/download/archive/4.8-stable/). No hace falta .NET.
3. Elegí **Importar** en el gestor, seleccioná `GodotBollini/project.godot` y abrí el proyecto. La primera vez se preparan los recursos gráficos y el audio.
4. Cuando termine la importación, pulsá **F5**. Elegí **Nueva partida** o **Cargar partida**. Si el juego no recibe el ratón, hacé clic dentro de la ventana.

El proyecto contiene los recursos ya convertidos. Se puede jugar sin conexión. La carpeta puente es para desarrollo.

## Vuelta por el barrio en la 0.4

La zona de trabajo comprende 1.500 metros alrededor de La Dama. Las cuatro familias de edificios recrean las formas de las fotos de referencia. Su distribución es una interpretación para el juego. Las ochavas, cúpulas, voladizos y marcos tienen volumen. Las medianeras comparten texturas de revoque, escurrimiento, salitre y humedad.

Con la partida abierta, **F2** te lleva al siguiente punto de prueba. Es un traslado del personaje dentro del mapa y podés seguir caminando desde ahí. **R** vuelve al pasaje.

| Pulsación de F2 desde el inicio | Lugar para revisar |
|---|---|
| 1 | Kiosco de Peña y Laprida. Rodeá el frente y apretá E para hablar con el vendedor. |
| 2 | Chapas y afiches del baldío de Peña. |
| 3 | Retroexcavadora, vallas y balizas en Pacheco de Melo. |
| 4 y 5 | Dos de los cinco diseños de puertas y zaguanes. |
| 6 a 9 | Torre con cúpula, edificio celeste, esquina curva y casa del reloj. |

Si venís de la 0.3.1, **Cargar partida** conserva el progreso. Si tu ubicación anterior coincide con una construcción nueva, el juego busca un punto libre cercano.

El parche contiene solo los cambios desde la 0.3.1. Cerrá Godot y extraelo sobre una copia de la carpeta que contiene GodotBollini, puente y Vistas. Aceptá reemplazar los archivos de esa copia. Si hiciste modificaciones propias, conservá el original para comparar e integrar los cambios.

Las imágenes 11 a 21 de Vistas son renders de control por software de las mallas del barrio. El cielo y la bruma son aproximados. No incluyen la interfaz.

## Corrección de las esquinas en la 0.3.1

Los postes de semáforo se apoyan en la vereda. Solo los brazos elevados se proyectan sobre los carriles. Las franjas de la senda se cortan antes del cordón. Podés ver el cruce de Peña y Laprida con **7** y volver al pasaje con **R**.

Si venís de la 0.3, abrí el proyecto nuevo y elegí **Cargar partida**. El nombre de la aplicación y los datos de guardado se mantienen.

## Qué mirar en la versión 0.3

Si jugabas en la 0.2 con la misma cuenta de Windows, elegí **Cargar partida**. El nombre del proyecto y el formato de guardado se mantienen. Nueva partida puede reemplazar el progreso local.

- Con **1** mirá los adoquines y las juntas cerca del cordón. Pasá a la noche con **T** y probá la lluvia con **L** para comparar los reflejos y los faroles que titilan.
- Usá **3** para ver los balcones del pasaje. Con **7** llegás a Peña y Laprida, donde se distinguen las ópticas vehiculares y peatonales, los canteros y las fachadas. Caminá una cuadra y mirá hacia los tenders.
- Con lluvia, abrí el teléfono con **M** y seguí caminando. Se moja el vidrio y la otra mano pasa un paño. Con el celular abierto podés adelantar la limpieza con **L** cuando haya gotas.
- Cerrá el teléfono y usá **6** para ir al kiosco. Comprá el paquete con **E** y las opciones del diálogo. Apretá **F** una vez por gesto y esperá a que baje la mano. El contador descuenta una unidad al terminar la cuarta pitada.

En la carpeta Vistas del ZIP hay imágenes de control y una comparación de Las Heras y Pereyra Lucena antes y después de la corrección. Las escenas exteriores se renderizaron por software con geometría del proyecto y un cielo de prueba. Las de las manos muestran las capas de animación sobre un fondo de referencia. La iluminación, la interfaz y el movimiento finales se ven al ejecutar el juego.

## Una vuelta por Bollini

- Empezá caminando hacia la entrada iluminada de La Dama. Apretá **E** y, ya en el zaguán, mirá hacia la pared izquierda para leer la historia de la dama de blanco. Con **Tab** alternás la nota y el álbum. Con las flechas recorrés el archivo.
- En la barra acercate a Lionel y hablale con **E**. Elegí con el ratón o con **1** y **2**. Para la apuesta, marcá un número del 1 al 6 y confirmá con **E**. Un acierto deja el fernet gratis. Si no acertás cuesta $15.000.
- Podés barrer los tres montículos y cobrar $6.000, o lavar tres piezas de vajilla y cobrar $9.000. Para cobrar, volvé a la barra. La ayuda a la mamá de Lionel queda anotada para cuando se construya la Fundación.
- El pianista hace una primera interpretación y va al mostrador. Pasa allí 120 minutos del juego y vuelve al piano. El tiempo del bar se puede acelerar con **Y**.
- En el kiosco, **E** permite comprar 10 cigarrillos por $5.000. **F** corresponde a una pitada. Se descuentan después de cuatro.
- Abrí el celular con **M**, elegí **Mapa**, tocá un lugar y después **Cómo llegar**. En la calle también podés pulsar **Buscar**, escribir una dirección como Peña 2650 y elegir **Viaje rápido**. El minimapa sigue el recorrido a pie. En la ciudad la ruta se calcula por la red de veredas y, si falta una conexión, se marca la dirección directa. EcoBici es una estación simulada.

## Controles

| Teclas | Acción |
|---|---|
| WASD o flechas | Caminar |
| Ratón | Mirar. Con el teléfono abierto, mantené el botón derecho |
| Mayús o C | Correr mientras mantenés Mayús o alternar la carrera |
| Espacio | Saltar |
| E | Interactuar, entrar, salir o avanzar en la conversación |
| M | Sacar o guardar el celular |
| F | Dar una pitada |
| P o Esc | Pausa, guardar o salir al menú. Esc también cierra ventanas |
| T / Y | Cambiar la hora / alternar el ritmo entre 2, 8 y 24 minutos por segundo |
| L | Alternar entre clima automático, lluvia y seco. Con el celular abierto, limpiar el vidrio |
| V | Silenciar o activar el sonido |
| R | Volver al pasaje sin perder el progreso |
| F1 / G | Ver controles / alternar pantalla completa |
| F2 | Avanzar por las nueve vistas urbanas |
| I / B | Mostrar datos gráficos / iniciar o cancelar una medición de 20 segundos |
| 1 a 3 | Pasaje, ochava y balcones |
| 4 a 6 | Zaguán, barra y kiosco |
| 7 a 9 | Peña y Laprida, baldío de Peña y recorte del zaguán |

## Partidas

El juego guarda en la computadora al empezar, durante el recorrido, al terminar una interacción y al pausar. En el menú de pausa también podés guardar manualmente. Los archivos están en `user://bollini.json` y `user://respaldo.json` dentro del directorio de datos del juego. Se mantiene una partida local y la copia inmediata anterior.

### Importar una partida de la web 32

Es opcional. Si querés empezar de cero, alcanza con elegir Nueva partida.

1. Abrí la versión web en el mismo navegador y perfil en el que jugaste. Abrí las herramientas de desarrollador de Chrome con F12. En **Aplicación → Almacenamiento → Almacenamiento local**, elegí el dominio del juego.
2. Buscá la clave `vivir-su-vida.ba.partida`. Copiá solo el valor de esa fila. Es un texto JSON que empieza con una llave. No copies otras filas ni compartas el almacenamiento de tu navegador.
3. Pegalo en el Bloc de notas y guardalo como **partida.json** en UTF-8, eligiendo Todos los archivos para que no quede como .txt.
4. Con el juego en el menú inicial en una ventana independiente, arrastrá el archivo sobre el menú y elegí **Importar partida web**. En el editor podés desactivar el modo de juego incrustado para que el juego se abra en una ventana independiente. Cancelar conserva la partida actual.

Se trasladan ubicación, orientación, hora, clima, plata, inventario, tareas y estado del pianista. La ruta del GPS se elige de nuevo. Si el punto original queda fuera del radio de 1.500 metros, empezás en Bollini con tu progreso. Si la ubicación está obstruida, se busca un lugar transitable cercano. El navegador conserva su propia partida. [Consulta del almacenamiento local en Chrome](https://developer.chrome.com/docs/devtools/storage/localstorage).

## Cómo probar la placa

Pulsá **I** para ver el adaptador gráfico y los FPS. Con **B** se recorren cinco vistas en unos 20 segundos. La medición pide desactivar la sincronización vertical y al terminar vuelve a la configuración anterior. El controlador de video puede imponer su propio límite. Se excluyen los primeros 400 milisegundos de cada cámara. No cambies la resolución ni salgas de la ventana durante la prueba.

El resultado muestra el promedio y el P95 del tiempo de cuadro. Un P95 de 25 ms significa que el 95 % de los cuadros tardaron hasta 25 ms. Para comparar, usá la misma resolución y tomá la segunda pasada. Probá también la caminata fuera del pasaje, ya que la prueba fija no mide todos los cambios de sector.

## Generar el ejecutable

El perfil Windows Desktop está preparado para x86-64 con datos integrados. Instalá las plantillas de exportación que coincidan con la versión del editor. Elegí **Proyecto → Exportar → Windows Desktop → Exportar proyecto** y guardá el ejecutable fuera de la carpeta del juego. Para probar la versión de lanzamiento, desmarcá la opción de depuración. El ZIP contiene el proyecto editable, sin el editor, las plantillas ni el .exe.

[Exportación de Godot](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html) · [Windows](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html)

## Alcance y créditos

El pasaje y el bar conservan el modelado detallado. Fuera del pasaje, el radio de 1.500 m mantiene las colisiones del piso planas. Las baldosas levantadas y los baches tienen relieve visual. Los edificios combinan fachadas texturizadas con balcones tridimensionales en los frentes seleccionados. Los objetos de detalle se cargan por sector. Al cruzar el límite del sector central se puede notar el cambio de malla. El buscador permite encontrar tramos de calle por altura aproximada, kioscos, sitios, obras y baldíos, dentro del radio del juego. El mapa permite elegir entre ir a pie y viaje rápido.

Material del juego web v32. Cartografía y relieve adaptados de los datos del Gobierno de la Ciudad Autónoma de Buenos Aires bajo [CC BY 2.5 AR](https://creativecommons.org/licenses/by/2.5/ar/) y de [© colaboradores de OpenStreetMap](https://www.openstreetmap.org/copyright) bajo [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Las escenas son interpretaciones para el juego. Las fotos recreadas y la crónica del fantasma forman parte de la ficción.

Se conservaron las adaptaciones de la versión web de El Choclo de Ángel Villoldo, a partir de la edición de O Malho n.º 573 de 1913, y de los compases 3 a 12 de la Gymnopédie n.º 1 de Erik Satie, edición histórica de E. Baudoux. El bis modifica el tempo y la ejecución. El pianista es un personaje de ficción. Motor [Godot Engine](https://godotengine.org/license/).
