# DimAway para Mac

**Deja que tu agente de IA trabaje de noche sin iluminar la habitación.**

DimAway es una app gratuita y de código abierto para quienes dejan un **Mac mini** en marcha. Oscurece los monitores mientras el Mac sigue trabajando. En **Modo agente**, los agentes y las aplicaciones de escritorio remoto compatibles pueden seguir viendo y usando el escritorio.

![Ilustración del Modo agente. Los dos monitores del Mac mini se oscurecen mientras en el portátil remoto se siguen completando tareas.](images/AgentDemo.svg)

**[Descargar para Mac](https://github.com/Alexmmarin94/dimaway/releases/download/v0.1.11/DimAway.dmg)** · [Todas las versiones](https://github.com/Alexmmarin94/dimaway/releases) · [English](../README.md)

Mac con chip de Apple · macOS 14 o posterior · Disponible en inglés y español · Sin registro

## Por qué existe el Modo agente

Imagina que dejas a un agente probando una compra en tu web. Necesita leer la página, rellenar campos y pulsar botones. Si cubres el escritorio con una ventana negra, el agente puede ver esa misma ventana en sus capturas. Si pones las pantallas en reposo, puedes perder la conexión remota.

**El Modo agente oscurece la imagen que reciben los monitores y deja las ventanas a disposición del agente.** En una prueba con un Mac mini y dos monitores, ambos se oscurecieron mientras el escritorio seguía visible en Chrome Remote Desktop. El doble clic funcionó a distancia sin devolver la imagen a los monitores.

## Qué modo elegir

| Modo | Cuándo usarlo |
| --- | --- |
| **Modo agente** | Trabaja a distancia o deja que un agente navegue con los monitores oscuros. Espacio y doble clic siguen funcionando en las apps. Para recuperar la imagen, pulsa **Esc 5 veces en 3 segundos**. |
| **Acceso remoto** | Deja una tarea en marcha y vuelve a comprobarla más tarde. La vista remota también puede quedar negra. **Espacio** o **doble clic** devuelven la imagen en ambos sitios. |
| **Ahorro máximo** | Deja que se exporte un vídeo mientras estás cerca. DimAway pide a macOS que ponga las pantallas en reposo. Puedes perder la conexión remota y el Mac puede bloquearse. |

<p align="center">
  <a href="images/AgentMode.png"><img src="images/AgentMode.png" width="31%" align="top" alt="Modo agente con el aviso de emergencia y el temporizador"></a>
  <a href="images/RemoteAccess.png"><img src="images/RemoteAccess.png" width="31%" align="top" alt="Acceso remoto con dos monitores de distinto brillo"></a>
  <a href="images/MaxSavings.png"><img src="images/MaxSavings.png" width="31%" align="top" alt="Ahorro máximo con el aviso sobre la conexión remota"></a>
</p>
<p align="center"><em>Capturas de la app en inglés con lecturas de ejemplo. Pulsa una imagen para ampliarla.</em></p>

## Un Mac con varios monitores

DimAway detecta cada pantalla. Cuando el monitor lo permite, baja el brillo físico al mínimo y lo restaura al volver. Si un adaptador o un conmutador impide regularlo, el icono **ⓘ** te explica por qué ese monitor puede seguir emitiendo luz.

Puedes elegir cuánto dura cada sesión y probar cualquier modo durante diez segundos. DimAway funciona en tu Mac sin grabar la pantalla ni cambiar las reglas de bloqueo. Para usarlo a distancia necesitas tu cliente de escritorio remoto habitual.

[Instalación](#instalación-en-mac-con-chip-de-apple-y-macos-14-o-posterior) · [Probar el Modo agente](AGENT.md) · [Chrome Remote Desktop](#chrome-remote-desktop) · [Recuperación](#recuperación)

## Instalación en Mac con chip de Apple y macOS 14 o posterior

Si actualizas, sal de DimAway. En [Descargas de GitHub](https://github.com/Alexmmarin94/dimaway/releases) elige **un solo archivo**.

- **DimAway.dmg** abre una ventana con DimAway y la carpeta Aplicaciones. Arrastra la app a la carpeta. Deja abierta esa ventana para tener a mano las instrucciones y el acceso **Privacy**.
- **DimAway.zip** contiene la misma aplicación sin el instalador. Si no se descomprime solo, haz doble clic en el ZIP. En Finder arrastra la app extraída a **Aplicaciones**. El archivo «Source code» de GitHub solo contiene el código fuente.

Acepta **Reemplazar** si Finder lo pide y abre DimAway desde **Aplicaciones**. El ZIP evita tener que abrir una imagen de disco. macOS comprueba la app igualmente en los dos casos.

<img src="images/Installer.png" width="510" alt="Vista previa del instalador con el acceso Privacy abajo a la derecha">

### Si solo ves «Mover a la papelera» y «Listo»

1. Si Apple indica que no ha podido verificar DimAway, pulsa **Listo** (*Done*). Si el aviso habla de daños o software malicioso, detente.
2. Vuelve a la ventana del DMG y haz doble clic en **Privacy** (puede verse como **Privacy.inetloc**). Si macOS pregunta si el enlace «Privacy» puede abrir **Ajustes del Sistema** (*System Settings*), pulsa **Abrir** (*Open*). Este paso solo abre los ajustes.
3. Entra en **Privacidad y seguridad** (*Privacy & Security*) si el enlace no te ha llevado allí o si elegiste el ZIP.
4. En **Seguridad**, busca el aviso de **DimAway**. Solo si confías en la descarga, pulsa **Abrir igualmente** (*Open Anyway*) y confirma en macOS. El botón suele estar disponible durante una hora tras el intento de apertura. Si ha pasado más tiempo, intenta abrir DimAway desde Aplicaciones de nuevo.

**Si falta el texto del instalador**, expulsa las imágenes de DimAway que estén montadas en la barra lateral de Finder. Vuelve a abrir el DMG nuevo. Desde la 0.1.11, su ventana incluye el número de versión para distinguirlo de los anteriores.

Cuando la app se abra, puedes expulsar el DMG. [Guía de Apple](https://support.apple.com/es-es/guide/mac-help/mh40616/mac) · [Firma de DimAway](APPLE.md).

## Elige el modo en la ventana principal

**Acceso remoto** conserva la señal de vídeo y se selecciona al abrir la app. La imagen de Chrome Remote Desktop también puede quedar negra hasta que pulses Espacio o hagas doble clic. **Ahorro máximo** pide a macOS el reposo de todas las pantallas, con independencia de DDC/CI. Utiliza este modo experimental solo con el Mac a mano.

**Modo agente** intenta oscurecer la salida física mientras el escritorio queda disponible para el control remoto. Pruébalo primero con alguien junto al Mac. En este modo, Espacio y doble clic se usan en las aplicaciones. Para volver, **pulsa y suelta Esc 5 veces en 3 segundos**. También puedes usar **Control + Mayúsculas + Espacio** o **Restaurar pantallas**. La app muestra el aviso antes y durante la sesión. Mientras esté activa, Esc sin modificadores queda reservado para la salida. [Prueba del modo agente paso a paso](AGENT.md).

Con tres o más monitores, desplázate dentro de la lista en **Acceso remoto**, **Modo agente** o **Ajustes**. Podrás ver la cuarta pantalla y las siguientes sin que la ventana siga creciendo. Los botones se quedan en su sitio.

### Los mismos dos botones en los tres modos

Ambos botones están disponibles desde que se detectan las pantallas, aunque aún se esté leyendo el brillo. Puedes empezar directamente sin hacer una prueba previa.

- **Probar 10 segundos** inicia una sesión de diez segundos en el modo elegido. No cambia la duración guardada.
- **Activar descanso** utiliza la **Duración** que aparece encima de los botones. Por defecto es **Hasta que vuelva** en Acceso remoto y Ahorro máximo. El Modo agente empieza con **1 minuto**. Pulsa en esa fila para elegir 15 minutos, 1 hora, 8 horas o introducir horas, minutos y segundos y pulsar **Aplicar**. Elige **Hasta que vuelva** para cancelar el temporizador de sesiones futuras. Cada modo recuerda su propio ajuste.

### Ahorro máximo

1. Pulsa **Probar 10 segundos** o **Activar descanso**. DimAway pide a macOS que evite el reposo por inactividad del ordenador y que deje dormir las pantallas. No cambia el brillo ni las entradas de los monitores.
2. Si hay temporizador, empieza cuando macOS comunica el reposo. Al terminar, DimAway pide la reactivación al sistema. La vuelta puede tardar y macOS puede pedir la contraseña.
3. Pulsa una tecla o mueve el ratón para volver cuando quieras. Si macOS comunica una vuelta antes de que venza el temporizador, verás un aviso. Una app también puede despertar las pantallas. DimAway respeta esa reactivación y no vuelve a pedir el reposo.

**La conexión remota puede interrumpirse o no iniciarse.** La confirmación de macOS se refiere al conjunto de pantallas. Un conmutador puede seguir enviando señal y una automatización puede despertar las pantallas. Si la app se cierra a la fuerza durante la prueba, usa el teclado o el ratón del Mac.

## Uso diario con Acceso remoto

En este modo, las demás teclas pueden llegar a las aplicaciones mientras las pantallas están oscuras.

Abre DimAway. La aplicación detecta las pantallas y elige un método para cada una. Por defecto intenta reducir el brillo al mínimo en cada monitor identificado. El ajuste se llama **Brillo mínimo + negro (auto)**. La app respeta los cambios que hayas guardado. En la ventana principal tienes juntos **Probar 10 segundos** y **Activar descanso**. Para recuperar la imagen pulsa y suelta **Espacio** o haz **doble clic en cualquier pantalla**. Basta con una de las dos acciones.

## Prueba opcional

Hazla delante del Mac. Apunta el brillo de cada pantalla en su menú físico y evita cambiar de entrada durante la prueba. Si usas un KVM, mantén seleccionado el Mac.

1. Abre DimAway. La primera detección consulta el brillo. Un valor como **Brillo al 42%** indica que se ha podido leer el monitor. La escritura se comprueba después. Si ves **Solo imagen**, la app dejará el brillo físico sin cambios.
2. Pulsa **Probar 10 segundos** y espera sin pulsar Espacio ni hacer doble clic. DimAway cubre primero todas las pantallas con una capa negra opaca. Entonces empieza la cuenta de diez segundos y se consulta el brillo. Si alguna consulta tarda o falla, la capa sigue puesta. Al vencer, DimAway quita el negro e intenta recuperar el brillo de cada pantalla. Las comunicaciones físicas pueden tardar unos segundos más.
3. Revisa las filas y el menú físico. Una secuencia como **Brillo 42% → 0% → 42%** confirma el nivel inicial, el mínimo y la restauración según las lecturas del monitor. **Brillo sin cambios · 42%** indica que el monitor sigue devolviendo el valor original. **Brillo mínimo sin confirmar** puede significar que limita el mínimo, que ignora la escritura o que falló la consulta. Comprueba también que el brillo vuelve al valor anotado.
4. Si quieres comprobar la vuelta manual, repite la prueba y pulsa **Espacio** o haz **doble clic** antes de que transcurran los diez segundos. Puedes usar **Activar descanso** con o sin esta comprobación.

## Qué hace cada método

En **Ajustes → ¿Qué hace cada método?** puedes comparar las cuatro opciones. La ficha ⓘ de cada pantalla explica también el método elegido.

| Método | Cuándo usarlo |
| --- | --- |
| Brillo mínimo + negro (auto) | La opción inicial. Intenta leer, bajar y restaurar el brillo. Añade una capa negra y, si se puede, ajusta temporalmente la salida de color. |
| HDMI alternativo (experimental) | Si falla la comunicación por HDMI, prueba otra dirección de control con el mismo cable. Exige dos lecturas coincidentes antes de intentar cambiar el brillo. |
| Solo imagen | Omite el control del brillo físico. Mantiene la capa negra y el ajuste temporal de color cuando está disponible. |
| Capa negra | Evita tanto las consultas de brillo como los cambios de color. Puede quedar luz visible. |

El cambio se guarda inmediatamente. Mientras aparezca **Comprobando brillo…** puedes cambiar de método, pulsar **Listo** o iniciar el descanso. Solo se vuelve a consultar el monitor modificado. Las respuestas antiguas se descartan. **Detectar de nuevo** actualiza todas las pantallas.

<img src="images/Methods.png" width="340" alt="Comparativa de métodos para cada monitor">

## Por qué dos pantallas pueden verse distintas

Pasa el cursor por **ⓘ** para leer un resumen o pulsa el icono para ver el diagnóstico y la limitación. Desde la ficha puedes abrir **Ajustes de pantalla** si la app ha podido identificar ese monitor de forma única. El color naranja indica que alguna operación ha fallado o ha quedado sin confirmar.

El Mac puede enviar vídeo y reconocer el modelo sin conseguir enviar órdenes de brillo. El brillo físico de un monitor externo se controla por un canal llamado DDC/CI. Cada conexión puede dar un resultado distinto, incluso con el mismo conmutador. Estos ejemplos describen las lecturas de una instalación concreta.

| Pantalla y lectura | Qué significa y qué hacer |
| --- | --- |
| **MSI MP273A** · Brillo 59% → 0% → 59% | El monitor confirmó los tres valores. DimAway pudo bajar la retroiluminación y restaurarla. Mantén **Brillo mínimo + negro (auto)**. |
| **Samsung C27F390** · Solo imagen · Brillo sin cambios · ⓘ Falló el envío DDC/CI | El Mac detectó el monitor, pero falló el envío de la consulta. Sin conocer el valor que debería restaurar, DimAway deja intacto el brillo. En un LCD la luz puede atravesar los píxeles negros y hacer que parezcan grises. Si **HDMI alternativo** también falla, elige **Capa negra** solo en esa pantalla para evitar consultas innecesarias. |

Si al poner el brillo a cero desde el menú del propio Samsung desaparece el gris, la retroiluminación explica la diferencia. **Capa negra** conserva el nivel que elijas en el monitor. La app no puede automatizar ese ajuste mientras falle la comunicación. El mensaje de envío por sí solo no permite distinguir entre un problema del puerto, del adaptador, del conmutador o del monitor, ni implica que todos los C27F390 tengan esa limitación.

<img src="images/MonitorHelp.png" width="306" alt="Ayuda de un monitor con brillo sin cambios">

## Resultados de la detección

| Resultado | Significado |
| --- | --- |
| Sin canal de brillo | DimAway no pudo asociar la pantalla con un canal de control seguro. |
| Falló el envío DDC/CI | No se pudo enviar la consulta de brillo. |
| Falló la lectura DDC/CI | Se envió la consulta, pero falló la operación de lectura. |
| DDC/CI sin respuesta | La lectura devolvió datos vacíos. |
| Brillo no compatible | El monitor respondió que no admite este control. |
| Lectura inválida | La respuesta llegó dañada o fuera de rango. |
| Tiempo agotado o fallo de lectura | La consulta tardó demasiado o se interrumpió. |
| Brillo sin cambios en Solo imagen o Capa negra | El método seleccionado omite el control físico. |

## Qué probar con un conmutador

El Mac puede recibir nombres de modelos genéricos o desactualizados. Usa la orientación y la respuesta real de cada pantalla. Con un conmutador HDMI doble puede haber dos rutas distintas que conviene probar por separado.

| Ruta | Conexiones de ejemplo | Comprobación |
| --- | --- | --- |
| A | HDMI del Mac → KVM → monitor horizontal | Compara el brillo del menú físico con la lectura de DimAway. |
| B | USB-C → adaptador HDMI → KVM → monitor vertical | Repite la prueba aunque la ruta A haya funcionado. |

En el engranaje de ajustes puedes elegir por pantalla **Capa negra**, **Solo imagen**, **HDMI alternativo (experimental)** o **Brillo mínimo + negro (auto)**. Para aislar un problema, deja una pantalla en capa negra y prueba automático en la otra. Invierte la selección y repite. Los ajustes se recuerdan localmente por identificador. Si la identidad es ambigua, DimAway utiliza la capa sin escribir en el hardware.

Pulsa **Detectar de nuevo**. DimAway intenta hasta siete variantes de lectura, con esperas de hasta 300 ms, y recuerda durante la ejecución la que funcionó en cada monitor. Deja el cableado como está. Si existe una opción DDC/CI en el menú del monitor, comprueba que esté activa. Un adaptador puede transmitir vídeo y bloquear DDC/CI. Introducir el nombre del monitor manualmente no abre ese canal.

Si aparece **Falló el envío DDC/CI**, selecciona **HDMI alternativo (experimental)** solo para la pantalla afectada. DimAway prueba otra dirección DDC del mismo servicio y exige dos lecturas válidas e iguales. Si aparece un porcentaje, haz una prueba rápida y verifica los tres niveles. Si falla, puedes usar **Capa negra** para evitar nuevas consultas. Vuelve al modo automático si quieres repetir la detección del brillo. La compatibilidad depende del monitor, el puente HDMI y el conmutador.

**Restaura antes de cambiar al otro ordenador.** El brillo físico pertenece al monitor y puede afectar también a la otra entrada. Si el KVM mantiene una pantalla virtual conectada, macOS puede no avisar del cambio. Para alternar a menudo entre equipos, prueba el modo sin brillo físico.

## Chrome Remote Desktop

En Acceso remoto, el ahorro se limita al brillo mínimo verificable con señal activa. DimAway solicita que el Mac y las pantallas sigan despiertos durante el descanso. No envía órdenes de apagado ni de espera. No controla la red, Chrome Remote Desktop ni la política de bloqueo de macOS.

1. Con el Mac a mano, verifica que Chrome Remote Desktop funciona en condiciones normales. Cierra la conexión remota.
2. En DimAway, abre **Ajustes → Probar → Prueba remota · 60 s**. Cuando las pantallas estén negras, inicia una conexión nueva desde otro dispositivo.
3. Dentro del escritorio remoto, pulsa y suelta **Espacio** o haz **doble clic**. La capa negra puede cubrir la imagen remota. Comprueba que ves el escritorio y que responde antes de que transcurra el minuto.
4. Si no puedes conectar o no llega el gesto, espera al minuto. DimAway quita el negro automáticamente e intenta restaurar el brillo. Si lo necesitas, usa el doble clic local. Evita el descanso sin límite hasta comprobar la recuperación desde tu cliente.

El mensaje **Gesto recibido** solo confirma que llegó la pulsación o el doble clic. La app no distingue un gesto local de uno remoto. Si vuelve por tiempo, no se considera un gesto válido.

En Acceso remoto, un panel en cada pantalla recoge los clics. Puede impedir que una automatización controle el ratón del escritorio o un doble clic automatizado puede activar la restauración. Los agentes que usan capturas pueden ver la capa. Si macOS bloquea la sesión por su política de seguridad, necesitarás desbloquearla de la forma habitual.

## Recuperación

- **Modo agente** — pulsa **Esc 5 veces en 3 segundos** en el teclado del Mac, aunque se haya perdido la conexión remota. Si usas un KVM, selecciona el Mac. También tienes **Control + Mayúsculas + Espacio** o el botón **Restaurar pantallas**.
- **Espacio en Acceso remoto** — pulsa y suelta la tecla sin modificadores.
- **Doble clic en Acceso remoto** — hazlo en cualquier pantalla con el botón principal del ratón.
- **Otra vía** — vuelve a abrir DimAway. Si la app ya está en ejecución, se solicita la restauración.
- **Después de un cierre inesperado** — abre DimAway de nuevo. Si faltan pantallas, selecciona el Mac en el KVM, reconéctalas por los mismos puertos y pulsa **Restaurar pantallas**. Una misma salida puede tener otro identificador después de cambiar el cableado.
- **Si el brillo sigue bajo** — usa los controles físicos. Si la gamma sigue negra, cierra la app y vuelve a abrirla. Como último recurso ante una tabla que sigue a cero, DimAway pide a macOS recargar ColorSync, lo que puede afectar a otras pantallas.
- **Si queda una copia pendiente de una pantalla retirada o con otro identificador** — el archivo `~/Library/Application Support/DimAway/session.json` guarda la recuperación. Solo cuando hayas comprobado y recuperado manualmente todos los valores, cierra la app y mueve ese archivo a otra carpeta para conservarlo antes de volver a abrir. No compartas el archivo, contiene identificadores del equipo.

## Cómo comparar resultados

Mantén la misma iluminación y contenido, sin otras utilidades que regulen el brillo. Compara los métodos, uno cada vez. Si dispones de medidor, mide cada monitor por separado con los mismos ajustes. El negro visual de un LCD puede seguir dejando pasar luz. El valor cero tampoco garantiza retroiluminación apagada.

Anota para cada pantalla el puerto y adaptador, el método aplicado, el brillo inicial, si se verificó el mínimo, el brillo al volver, si funcionó el gesto remoto y, si los mediste, los vatios. No hacen falta números de serie. Prueba también un segundo escritorio, una app a pantalla completa y una tarea gráfica no crítica antes de dejar el equipo sin supervisión.

[Casos de uso, alternativas y límites para agentes](DEMANDA.md)
