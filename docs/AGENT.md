# Modo agente · Experimental

Utilízalo para probar si un agente o una persona que controla tu Mac a distancia puede seguir usando las aplicaciones mientras los monitores locales se ven negros. El Mac conserva la señal de vídeo. El ratón y el teclado locales continúan activos y macOS mantiene sus reglas de bloqueo. **No lo uses para proteger información privada.**

## Prueba con alguien delante del Mac

1. Abre un documento sin información sensible en TextEdit. Desde un segundo dispositivo, conecta Chrome Remote Desktop al Mac y confirma que ves y controlas el documento.
2. En la ventana de DimAway elige **Agent mode** y pulsa **Test for 10 seconds**. Comprueba en persona cada monitor. El contenido debería desaparecer. Un LCD puede seguir emitiendo luz, en especial si el monitor no acepta órdenes de brillo.
3. En el cliente remoto deberías seguir viendo el escritorio y un contador que avanza en DimAway. Pulsa **Test click**. El número del botón debe aumentar. Comprueba también si puedes mover una ventana sin que vuelvan a encenderse las pantallas locales.
4. Si no haces nada, a los diez segundos debe volver el color original. Restaurar el brillo de los monitores compatibles puede tardar unos segundos más. Abre la **ⓘ** de cada monitor para ver los resultados. **Color restored** confirma una lectura del sistema. Solo alguien delante del monitor puede confirmar su aspecto.
5. Para una prueba más larga, deja **Duration** en un minuto y pulsa **Darken displays**. El modo agente recuerda su propia duración. Prueba con TextEdit desde el escritorio remoto o con tu agente. Escribe dos palabras separadas por un espacio, haz doble clic en una de ellas y comprueba que se selecciona. Pide al agente que lea la palabra en pantalla. El modo debe seguir activo.
6. Cierra la conexión remota y vuelve a entrar mientras alguien observa el Mac. Comprueba la imagen, el ratón y la salida antes de probar **Until I return**. Una sesión remota que ya estaba abierta puede comportarse de forma distinta a una conexión nueva.

## Cómo volver

- Durante el modo agente, pulsa **Control + Mayúsculas + Espacio** en el teclado del Mac o **Restore displays** desde la ventana de DimAway en el escritorio remoto. También puedes volver a abrir DimAway desde el Dock. Si tu cliente intercepta el atajo, usa el botón o espera al temporizador.
- En **Remote access**, Espacio o doble clic siguen restaurando las pantallas. Esos dos gestos quedan libres en **Agent mode** para que se puedan usar dentro de las aplicaciones.
- Si DimAway se cerró inesperadamente, vuelve a abrirlo para que recupere los ajustes guardados. No queda ningún temporizador ejecutándose tras un cierre forzado. [Guía de recuperación](ES.md#recuperación).

## Qué significa cada resultado

| Lo que observas | Qué hacer |
| --- | --- |
| Monitores negros y escritorio remoto legible que responde | Comprueba también las capturas del agente real y una conexión nueva. |
| Un gris luminoso sin contenido visible | La retroiluminación del panel puede seguir encendida. La ficha ⓘ indica si el monitor confirmó una bajada de brillo. El negro digital no equivale a reposo. |
| El monitor local aún muestra el escritorio o el puntero | El ajuste de color no cubre toda la salida en esa configuración. Interrumpe la prueba. Para tapar el escritorio en el uso normal, prueba **Remote access**. |
| Captura negra, imagen congelada o no puedes interactuar | Usa el atajo local o espera al temporizador. El cliente o el sistema pueden capturar de otra forma. Comprueba que la conexión habitual funciona con DimAway inactivo. |
| DimAway cancela el inicio | El modo requiere poder reservar el atajo y recuperar el color de todas las pantallas. Revisa la explicación junto al monitor. Si hay recuperación pendiente, resuélvela antes de volver a probar. |
| La sesión termina antes de tiempo | Una reconexión, un cambio de perfil, el reposo o el bloqueo pueden interrumpir el modo. DimAway intenta restaurar los ajustes. No reanuda el modo por su cuenta. |

Los cuatro métodos de **Remote access** solo determinan si el modo agente intenta ajustar el **brillo físico** de ese monitor. Automático y HDMI alternativo sí lo intentan. Solo imagen y Capa negra lo omiten. El modo agente siempre intenta aplicar el ajuste de color a cada monitor y nunca pone una ventana negra sobre el escritorio.

Para comunicar una incidencia basta indicar qué se veía en cada monitor, qué se veía en el cliente, si aumentó el contador de clics y cómo volvió la imagen. Evita compartir documentos privados, claves de acceso o números de serie.
