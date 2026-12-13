# Decisiones técnicas de la primera prueba

## Referencias revisadas

La tabla identifica las revisiones examinadas. Las licencias corresponden al repositorio de cada revisión. No hemos incorporado los proyectos completos ni sus dependencias.

| Referencia | Licencia | Código revisado y decisión |
| --- | --- | --- |
| [BlackoutSignal](https://github.com/is52hertz/BlackoutSignal/tree/b00311409beecab0d5a3e5c56285f33c115ca989) | MIT | `BlackoutController`, `BrightnessStore`, `HotKeyManager`, `PowerAssertionManager`, `OverlayManager` y `BSDisplayDDC`. Separar sesión y servicios. Guardar antes de escribir, exigir las dos aserciones y recoger el doble clic. |
| [Lights Out](https://github.com/sytalhas/lights-out/tree/905e88fcd442aa08615d9d987c29a013768eea56) | MIT con avisos adicionales en ACKNOWLEDGMENTS | `BlackoutService` y `BrightnessService`. La gamma y la retroiluminación son canales distintos. Guardar las tablas y evitar competir con otros controles de color. |
| [Brightout](https://github.com/in75142354/brightout/tree/2539ca52571918566dda3eecd9ec567bb2e2e8eb) | MIT | `ScreenBlackout`, `ConnectedDisplay` y `DDC`. Usar una identidad duradera, verificar cada escritura con lectura y tener una salida independiente de la imagen que vea el cliente remoto. |
| [Dimly](https://github.com/Punshnut/macos-dimly/tree/15250a0124f4062a18ab6c649b5888acd6c3087b) | AGPL-3.0 | `BlackoutManager`. Referencia conceptual para capas y reconexiones. Sin código incorporado. |
| [MonitorControl](https://github.com/MonitorControl/MonitorControl/tree/7cfe64500d19cbbcbf82121a91c826f658a403bd) | MIT | `AppleDisplay`, `OtherDisplay` y `Arm64DDC`. Separar las rutas nativa, Intel y Apple Silicon. Preferir no escribir si el bus es ambiguo. DDC en Intel queda pendiente. |
| [m1ddc](https://github.com/waydabber/m1ddc/tree/13d3c78010cf0d6e04cbfd5875cf55c2eaa2d5c7) | MIT | Se adaptan partes de `ioregistry.m`, `avservice.m` e `i2c.m` para el transporte de luminancia. [Aviso y licencia](../THIRD_PARTY_NOTICES.md) incluidos también en la app. |

## Arquitectura

- **DimAwayCore** contiene los datos, el protocolo de luminancia, el diario de recuperación y la máquina de estados. Las operaciones de pantalla se abstraen con `Desktop`. Las pruebas ejercitan la misma lógica con hardware simulado.
- **DimAway** combina SwiftUI y AppKit. `AppController` controla el ciclo de vida, la recuperación por Espacio o doble clic y la recuperación al abrir otra instancia. `MacDesktop` usa las pantallas lógicas de AppKit, sus coordenadas reales, tablas CoreGraphics y dos aserciones temporales IOKit. Cada panel recoge los clics. El atajo de Espacio se registra solo durante el descanso. Si falla el registro, el primer panel intenta recoger la tecla con foco local. Solo es opaco cuando hace falta una capa negra. El cursor se oculta y se vuelve a mostrar de forma equilibrada si macOS acepta la petición.
- **Hardware** ejecuta una operación por subproceso con un límite de espera de tres segundos. El proceso comprueba la identidad antes de escribir y vuelve a leer. **DisplayBridge** aísla las llamadas privadas a DisplayServices, CoreDisplay e IOAVService. Sus símbolos se resuelven al ejecutar. Una actualización de macOS puede cambiar su disponibilidad o comportamiento. La ruta experimental de DDC para Apple Silicon busca un único proxy externo bajo la ubicación de esa pantalla y contempla el puente MCDP29xx. Si no hay coincidencia directa, se compara la identidad EDID con las pantallas en línea y se exige una coincidencia única. Se prueban hasta siete perfiles de consulta con esperas de 50 a 300 ms. Se combinan lecturas de 11 o 12 bytes con desplazamientos 0 o 0x51. Se conserva como último recurso la variante de MonitorControl. Solo una respuesta válida permite seleccionar el perfil preferido por pantalla para la siguiente operación. El brillo y la identidad se consultan de nuevo en cada operación. Solo se solicita VCP 0x10. No hay órdenes de apagado, entrada o contraste.
- Los controles manuales permiten omitir rutas poco fiables. Un usuario que elige capa evita modificar tanto la retroiluminación como las tablas. Identificadores duplicados o ausentes también fuerzan capa. Las preferencias y el diario permanecen en el Mac.

## Envío DDC y reposo local

**HDMI alternativo** intercambia 0x37 y 0xB7 en el servicio IOAV de la misma pantalla. Es una opción experimental para puentes HDMI. La app no recorre direcciones arbitrarias. Valida dos lecturas de brillo antes de guardar el original y otras dos antes de cada escritura. El diario conserva la opción para restaurar tras un cierre inesperado.

**Ahorro máximo** utiliza una ruta independiente. Mantiene una aserción temporal contra el reposo por inactividad del sistema. Ejecuta la operación de una sola vez [displaysleepnow de pmset](https://github.com/apple-oss-distributions/PowerManagement/blob/main/pmset/pmset.m) sin modificar las preferencias de energía. Espera las notificaciones de reposo y reactivación de NSWorkspace. En la prueba solicita la reactivación mediante [IOPMAssertionDeclareUserActivity](https://github.com/apple-oss-distributions/IOKitUser/blob/main/pwr_mgt.subproj/IOPMLib.h). El permiso para una sesión sin temporizador solo vale para un uso tras ese ciclo. Las notificaciones no acreditan el estado físico de los paneles ni la conectividad remota.

## Ciclo y límites de recuperación en Acceso remoto

El núcleo toma muestras nuevas, verifica la lista de pantallas y guarda una copia atómica del brillo modificable y las tablas válidas. Las activaciones repetidas no vuelven a tomar la muestra. Si la lectura de gamma tras escribir no confirma negro, se usa una capa. Un fallo de cobertura cancela la sesión. No hay sondeo continuo que compita con otras apps de color, por lo que HDR, Night Shift, perfiles, protectores de pantalla y otras utilidades pueden cambiar el resultado.

Al restaurar se prioriza volver a ver el escritorio. Se recuperan las tablas, se retiran las capas y se liberan el cursor y las aserciones, incluso si hay una operación física en curso. El brillo se recupera mediante su valor bruto y se comprueba por lectura. Si falta un monitor, la copia pendiente se conserva. Al cambiar las pantallas se termina la sesión y se vuelve a detectar. El identificador combina UUID, fabricante, modelo y serie declarados por macOS. El KVM puede enmascararlos o conservarlos aunque cambie la conexión física.

Ante un cierre forzado, el temporizador ya no existe. La recuperación de brillo requiere volver a abrir DimAway con las pantallas conectadas. No se instala ningún agente permanente. No se han medido vatios, luminancia residual ni latencia de restauración en hardware real. La prueba local de diez segundos y las [comprobaciones de acceso remoto](ES.md#chrome-remote-desktop) deben preceder al uso prolongado.
