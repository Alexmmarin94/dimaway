## DimAway para Mac con chip de Apple · macOS 14 o posterior

Descarga **DimAway.dmg**. Si utilizas una versión anterior, sal de DimAway. Abre el nuevo instalador, arrastra **DimAway** a **Aplicaciones** y selecciona **Reemplazar**.

- En **Ajustes → Prueba remota · 60 s**, inicia una conexión nueva desde Chrome Remote Desktop cuando las pantallas ya estén negras. Haz doble clic o pulsa Espacio para volver. Si no llega el gesto, DimAway retira el negro al minuto. Comprueba el acceso con el Mac a mano antes de dejarlo sin supervisión.
- **Brillo mínimo + negro (auto)** prueba hasta siete formas de leer el brillo y recuerda durante la ejecución la que funcionó en cada monitor. La detección es automática y no requiere tocar el cableado. Se conserva la prueba local de 10 segundos.
- DimAway mantiene la señal activa y pide a macOS que evite el reposo por inactividad del sistema y las pantallas. No apaga monitores ni modifica la política de bloqueo. La conexión remota depende del equipo y de la red.
- Tras la prueba, una secuencia como **Brillo 65% → 0% → 65%** indica los niveles confirmados antes, durante y después. **Solo imagen** indica que DimAway oscurece la imagen sin cambiar el brillo físico. Algunos monitores, adaptadores y KVM impiden controlar el brillo. El valor cero puede dejar algo de luz en el panel.

Esta versión de prueba tiene firma local y aún no está notarizada por Apple. Si macOS impide la apertura y confías en la descarga, pulsa **Listo** y busca **Abrir igualmente** en **Ajustes del Sistema → Privacidad y seguridad**. [Guía de Apple](https://support.apple.com/es-es/102445).

El Mac sigue trabajando y DimAway no bloquea la sesión. Durante el descanso recoge los clics y reserva Espacio. Esto puede afectar a las automatizaciones gráficas. [Guía de uso](https://github.com/Alexmmarin94/dimaway/blob/main/docs/ES.md).

## English

For Apple Silicon Macs with macOS 14 or newer. Quit DimAway before updating. Open **DimAway.dmg** and drag DimAway into **Applications**. Try **Settings → Remote test · 60 sec** with your Mac nearby. Start a new Chrome Remote Desktop connection after the screens go dark. Press **Space** or **double-click** to return. The blackout ends automatically after one minute. Verify that you can reconnect and see the desktop before unattended use. The 10-second local test is still available.

**Minimum brightness + black (auto)** tries up to seven read profiles per display before falling back to visual dimming. DimAway keeps video active and requests idle sleep prevention for the system and displays. Saved choices are preserved. **Image only** means hardware brightness was left alone. Some monitors, adapters and KVMs block DDC/CI.

This preview is ad hoc signed and not notarized. macOS may block the first launch. DimAway intercepts clicks and Space during blackout and does not lock the session.
