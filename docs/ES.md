# DimAway en tu Mac

Esta versión experimental permite comparar métodos de oscurecimiento en cada pantalla. No necesita cuentas, conexión a Internet ni instalar m1ddc. No cambia la contraseña, la política de bloqueo o los ajustes permanentes de energía. **Durante el descanso en Acceso remoto, DimAway reserva Espacio para volver. El resto del teclado puede seguir enviando pulsaciones a otras aplicaciones.**

## Instalación en Mac con chip de Apple y macOS 14 o posterior

Si vas a actualizar, sal de DimAway y acepta reemplazar la versión anterior al copiar la nueva. Abre **DimAway.dmg**, arrastra **DimAway** a **Aplicaciones** y abre la app desde ahí. La versión de prueba tiene firma local y aún no está notarizada por Apple. macOS puede impedir la primera apertura. Si confías en el origen de la descarga, cierra el aviso con **Listo** y busca **Abrir igualmente** en **Ajustes del Sistema → Privacidad y seguridad** tras intentar abrirla. macOS controla ese aviso. Consulta la [guía de Apple](https://support.apple.com/es-es/102445).

## Elige el modo en la ventana principal

**Acceso remoto** conserva la señal de vídeo y se selecciona al abrir la app. Úsalo si vas a conectarte con Chrome Remote Desktop. **Ahorro máximo** pide a macOS el reposo de todas las pantallas, con independencia de DDC/CI. Utiliza este modo experimental solo con el Mac a mano.

### Ahorro máximo

1. Pulsa **Ahorro máximo → Probar reposo · 20 s**. DimAway pide a macOS que evite el reposo por inactividad del ordenador y que deje dormir las pantallas. No cambia el brillo ni las entradas de los monitores.
2. Observa si se apaga la retroiluminación. A los 20 segundos de la notificación de reposo, DimAway pide la reactivación. Puedes pulsar una tecla o mover el ratón en cualquier momento. Si macOS bloquea la sesión, desbloquéala de la forma habitual.
3. Tras las dos notificaciones del sistema, el botón cambia a **Poner pantallas en reposo**. Esta vez no hay temporizador. Para volver, usa el teclado o el ratón local. Tras este uso, la app volverá a ofrecer la prueba.

**La conexión remota puede interrumpirse o no iniciarse.** La confirmación de macOS se refiere al conjunto de pantallas. Un conmutador puede seguir enviando señal y una automatización puede despertar las pantallas. Si la app se cierra a la fuerza durante la prueba, usa el teclado o el ratón del Mac.

## Uso diario con Acceso remoto

Abre DimAway. La aplicación detecta las pantallas y elige un método para cada una. Por defecto intenta reducir el brillo al mínimo en cada monitor identificado. El ajuste se llama **Brillo mínimo + negro (auto)**. La app respeta los cambios que hayas guardado. En la ventana principal tienes juntos **Probar 10 segundos** y **Activar descanso**. Este último se habilita cuando vuelves manualmente durante una prueba. Para recuperar la imagen pulsa y suelta **Espacio** o haz **doble clic en cualquier pantalla**. Basta con una de las dos acciones.

## Primera prueba

Hazla delante del Mac. Apunta el brillo de cada pantalla en su menú físico y evita cambiar de entrada durante la prueba. Si usas un KVM, mantén seleccionado el Mac.

1. Abre DimAway. La primera detección consulta el brillo. Un valor como **Brillo al 42%** indica que se ha podido leer el monitor. La escritura se comprueba después. Si ves **Solo imagen**, la app dejará el brillo físico sin cambios.
2. Pulsa **Probar 10 segundos** y espera sin pulsar Espacio ni hacer doble clic. DimAway cubre primero todas las pantallas con una capa negra opaca. Entonces empieza la cuenta de diez segundos y se consulta el brillo. Si alguna consulta tarda o falla, la capa sigue puesta. Al vencer, DimAway quita el negro e intenta recuperar el brillo de cada pantalla. Las comunicaciones físicas pueden tardar unos segundos más.
3. Revisa las filas y el menú físico. Una secuencia como **Brillo 42% → 0% → 42%** confirma el nivel inicial, el mínimo y la restauración según las lecturas del monitor. **Brillo sin cambios · 42%** indica que el monitor sigue devolviendo el valor original. **Brillo mínimo sin confirmar** puede significar que limita el mínimo, que ignora la escritura o que falló la consulta. Comprueba también que el brillo vuelve al valor anotado.
4. Repite la prueba y pulsa **Espacio** o haz **doble clic** antes de que transcurran los diez segundos. Si la recuperación manual termina bien, se habilitará **Activar descanso**. Este botón mantiene el modo activo hasta que lo restaures o cambie la configuración de pantallas. DimAway recuerda el resultado al volver a abrirse si identifica las mismas pantallas y ajustes. Los cambios de método o de pantallas requieren otra prueba. Puedes repetirla en la misma ventana con **Probar 10 segundos**, sin cambiar de modo.

## Por qué dos pantallas pueden verse distintas

Pasa el cursor por **ⓘ** para leer un resumen o pulsa el icono para ver el diagnóstico y la limitación. Desde la ficha puedes abrir **Ajustes de pantalla** si la app ha podido identificar ese monitor de forma única. El color naranja indica que alguna operación ha fallado o ha quedado sin confirmar.

El Mac puede enviar vídeo y reconocer el modelo sin conseguir enviar órdenes de brillo. El brillo físico de un monitor externo se controla por un canal llamado DDC/CI. Cada conexión puede dar un resultado distinto, incluso con el mismo conmutador. Estos ejemplos describen las lecturas de una instalación concreta.

| Pantalla y lectura | Qué significa y qué hacer |
| --- | --- |
| **MSI MP273A** · Brillo 59% → 0% → 59% | El monitor confirmó los tres valores. DimAway pudo bajar la retroiluminación y restaurarla. Mantén **Brillo mínimo + negro (auto)**. |
| **Samsung C27F390** · Solo imagen · Brillo sin cambios · ⓘ Falló el envío DDC/CI | El Mac detectó el monitor, pero falló el envío de la consulta. Sin conocer el valor que debería restaurar, DimAway deja intacto el brillo. En un LCD la luz puede atravesar los píxeles negros y hacer que parezcan grises. Si **HDMI alternativo** también falla, elige **Capa negra** solo en esa pantalla para evitar consultas innecesarias. |

Si al poner el brillo a cero desde el menú del propio Samsung desaparece el gris, la retroiluminación explica la diferencia. **Capa negra** conserva el nivel que elijas en el monitor. La app no puede automatizar ese ajuste mientras falle la comunicación. El mensaje de envío por sí solo no permite distinguir entre un problema del puerto, del adaptador, del conmutador o del monitor, ni implica que todos los C27F390 tengan esa limitación.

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

La prueba remota reinicia la comprobación anterior. El mensaje **Gesto recibido** solo confirma que llegó la pulsación o el doble clic. La app no distingue un gesto local de uno remoto. Si vuelve por tiempo, no se considera un gesto válido.

Durante el descanso, un panel en cada pantalla recoge los clics. Puede impedir que una automatización controle el ratón del escritorio o un doble clic automatizado puede activar la restauración. Los agentes que usan capturas pueden ver la capa. Si macOS bloquea la sesión por su política de seguridad, necesitarás desbloquearla de la forma habitual.

## Recuperación

- **Espacio** — pulsa y suelta la tecla sin modificadores.
- **Doble clic** — hazlo en cualquier pantalla con el botón principal del ratón.
- **Otra vía** — vuelve a abrir DimAway. Si la app ya está en ejecución, se solicita la restauración.
- **Después de un cierre inesperado** — abre DimAway de nuevo. Si faltan pantallas, selecciona el Mac en el KVM, reconéctalas por los mismos puertos y pulsa **Restaurar pantallas**. Una misma salida puede tener otro identificador después de cambiar el cableado.
- **Si el brillo sigue bajo** — usa los controles físicos. Si la gamma sigue negra, cierra la app y vuelve a abrirla. Como último recurso ante una tabla que sigue a cero, DimAway pide a macOS recargar ColorSync, lo que puede afectar a otras pantallas.
- **Si queda una copia pendiente de una pantalla retirada o con otro identificador** — el archivo `~/Library/Application Support/DimAway/session.json` guarda la recuperación. Solo cuando hayas comprobado y recuperado manualmente todos los valores, cierra la app y mueve ese archivo a otra carpeta para conservarlo antes de volver a abrir. No compartas el archivo, contiene identificadores del equipo.

## Cómo comparar resultados

Mantén la misma iluminación y contenido, sin otras utilidades que regulen el brillo. Compara los métodos, uno cada vez. Si dispones de medidor, mide cada monitor por separado con los mismos ajustes. El negro visual de un LCD puede seguir dejando pasar luz. El valor cero tampoco garantiza retroiluminación apagada.

Anota para cada pantalla el puerto y adaptador, el método aplicado, el brillo inicial, si se verificó el mínimo, el brillo al volver, si funcionó el gesto remoto y, si los mediste, los vatios. No hacen falta números de serie. Prueba también un segundo escritorio, una app a pantalla completa y una tarea gráfica no crítica antes de dejar el equipo sin supervisión.
