## DimAway 0.1.4 · Mac con chip de Apple y macOS 14 o posterior

Sal de la versión anterior, abre **DimAway.dmg** y arrastra **DimAway** a **Aplicaciones**. Acepta **Reemplazar** si lo solicita el Finder.

### Acceso remoto

- **Probar 10 segundos** y **Activar descanso** están juntos en la ventana principal. La app cubre todas las pantallas de negro antes de consultar el brillo. El temporizador empieza con las capas colocadas. La ventana ya no se minimiza.
- Pulsa **Espacio** o haz **doble clic** durante la prueba para habilitar el descanso sin límite. Si no haces nada, la imagen vuelve sola. El brillo físico puede tardar unos segundos más en recuperarse.
- Pasa el cursor por **ⓘ** o pulsa el icono de cada monitor para ver qué ha funcionado, qué limitación tiene y cómo cambiar su método. [Ejemplo del Samsung C27F390 y el MSI MP273A](https://github.com/Alexmmarin94/dimaway/blob/main/docs/ES.md#por-qué-dos-pantallas-pueden-verse-distintas).

Si falla el envío DDC/CI, DimAway deja intacto el brillo físico de esa pantalla. Si también falla **HDMI alternativo**, **Capa negra** permite omitir las consultas. La luz del panel puede seguir siendo visible.

La capa puede verse también en Chrome Remote Desktop. Comprueba que puedes volver con Espacio o doble clic desde una conexión nueva mediante **Ajustes → Probar → Prueba remota · 60 s** antes de dejar el Mac solo.

**Ahorro máximo** mantiene su prueba de reposo de 20 segundos. Úsalo solo con el Mac a mano. Chrome Remote Desktop puede perder acceso y macOS puede pedir la contraseña.

Esta versión tiene firma local y aún no está notarizada. Si macOS la bloquea y confías en la descarga, busca **Abrir igualmente** en **Ajustes del Sistema → Privacidad y seguridad** tras intentar abrirla. [Guía de Apple](https://support.apple.com/es-es/102445).

## English

Quit DimAway, open **DimAway.dmg** and replace the copy in **Applications**. Requires Apple Silicon and macOS 14 or newer. This preview is ad hoc signed and not notarized.

- **Remote access** puts **Test for 10 seconds** next to **Darken displays**. Both cover every screen before checking brightness. Press Space or double-click during the test to enable unlimited use. The timer restores the picture automatically if you wait.
- Hover over or click **ⓘ** to understand the result and change settings for that display. If the brightness request fails even with **Alternate HDMI**, choose **Black overlay** to skip it. The backlight can still glow.
- The overlay may be visible remotely. Check a fresh Chrome Remote Desktop connection using **Settings → Test → Remote test · 60 sec** while near the Mac.
- **Max savings** still requests display sleep. Stay near the Mac as remote access can fail and macOS can lock.
