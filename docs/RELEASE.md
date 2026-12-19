## DimAway 0.1.6 · Modo agente experimental

Para Mac con chip de Apple y macOS 14 o posterior. Sal de la versión anterior, abre **DimAway.dmg** y arrastra **DimAway** a **Aplicaciones**. Acepta **Reemplazar** si lo solicita el Finder.

El nuevo **Modo agente** intenta oscurecer los monitores sin cubrir el escritorio que utiliza tu agente o cliente remoto. No requiere instalar servicios ni dar a DimAway permiso para grabar la pantalla. Su funcionamiento depende de la salida de color y del método de captura.

1. Con el Mac a mano, conecta el escritorio remoto y pulsa **Modo agente → Probar 10 segundos**.
2. Comprueba que los monitores locales se oscurecen mientras el contador avanza en el cliente remoto. Pulsa **Probar clic** y comprueba que cambia el número.
3. Para volver, pulsa **Control + Mayúsculas + Espacio** o **Restaurar pantallas**. La prueba termina sola. En este modo Espacio y doble clic siguen disponibles para las aplicaciones.
4. **Activar descanso** dura inicialmente un minuto. Configura la duración por separado en cada modo.

El teclado y el ratón locales siguen activos. Este modo no bloquea la sesión ni garantiza privacidad. Algunos monitores pueden seguir emitiendo luz. Si no se confirma el ajuste de color en todas las pantallas, DimAway detiene la sesión e intenta restaurarlas. El modo Acceso remoto conserva la vuelta con Espacio o doble clic.

[Guía de prueba con Chrome Remote Desktop y agentes](https://github.com/Alexmmarin94/dimaway/blob/v0.1.6/docs/AGENT.md)

La aplicación tiene firma local y aún no está notarizada. Si macOS la bloquea y confías en la descarga, busca **Abrir igualmente** en **Ajustes del Sistema → Privacidad y seguridad** tras intentar abrirla. [Guía de Apple](https://support.apple.com/es-es/102445).

## English

Quit DimAway, open **DimAway.dmg** and replace your copy in **Applications**. Requires Apple Silicon and macOS 14 or newer. This preview is ad hoc signed and not notarized.

**Agent mode** attempts to black out physical display outputs while keeping the desktop usable by agents and remote tools. Try **Test for 10 seconds** near the Mac. Check the physical displays, then watch the timer and press **Test click** remotely. Use **Control + Shift + Space** or **Restore displays** to return. Space and double-click remain available to apps. **Darken displays** defaults to one minute in this mode.

Capture behavior depends on your remote client. Local input remains active. This mode does not lock the Mac or guarantee privacy. If any display fails the output checks, DimAway stops and attempts to restore the previous settings.
