## DimAway 0.1.3 · Mac con chip de Apple y macOS 14 o posterior

Descarga **DimAway.dmg**, sal de la versión anterior y arrastra **DimAway** a **Aplicaciones**. Acepta **Reemplazar** si lo solicita el Finder.

### Dos modos en la ventana principal

- **Acceso remoto** se selecciona al abrir la app. Conserva la señal de vídeo e intenta reducir el brillo de cada pantalla. Para volver, pulsa Espacio o haz doble clic.
- **Ahorro máximo** pide a macOS el reposo de todas las pantallas mientras mantiene el Mac despierto. Funciona independientemente del control de brillo. Primero ofrece una prueba de 20 segundos con solicitud de reactivación automática. Cuando macOS confirma el ciclo, puedes iniciar el reposo hasta pulsar una tecla o mover el ratón.

**Prueba Ahorro máximo solo si tienes acceso físico al Mac.** Chrome Remote Desktop puede dejar de conectar y macOS puede pedir la contraseña. Una confirmación del sistema no mide el consumo ni garantiza que cada monitor esté apagado.

### Si falla el envío DDC/CI

En **Acceso remoto → Ajustes**, selecciona **HDMI alternativo (experimental)** únicamente en el monitor afectado. La app consulta otra dirección de control en la misma conexión. Exige dos lecturas coincidentes antes de intentar modificar el brillo. Si aparece un porcentaje, usa **Probar → Prueba rápida · 10 s**. Si persiste el error, el modo remoto solo oscurece la imagen de esa pantalla.

El menú **Probar** reúne las pruebas de 10 y 60 segundos. [Guía de uso](https://github.com/Alexmmarin94/dimaway/blob/main/docs/ES.md).

Esta versión tiene firma local y aún no está notarizada. Si macOS la bloquea y confías en la descarga, busca **Abrir igualmente** en **Ajustes del Sistema → Privacidad y seguridad** tras intentar abrirla. [Guía de Apple](https://support.apple.com/es-es/102445).

## English

Quit DimAway, open **DimAway.dmg** and replace the copy in **Applications**. Requires Apple Silicon and macOS 14 or newer. This preview is ad hoc signed and not notarized.

- **Remote access** keeps video active. For a display showing **DDC/CI send failed**, try **Settings → Alternate HDMI (experimental)** on that display only. Look for a brightness percentage and use **Test → Quick test · 10 sec**. Press Space or double-click to return.
- **Max savings** requests macOS display sleep for all screens and prevents idle system sleep. Test locally for 20 seconds first. After a confirmed cycle, select **Sleep displays** to sleep until keyboard or mouse activity. **Remote access may fail and macOS may lock.** Stay near your Mac when using this mode.
