# Pantallas oscuras con el Mac en marcha

**Hay peticiones explícitas de mantener la habitación a oscuras mientras se usa el Mac a distancia.** También hay aplicaciones que ya resuelven parte del problema. La oportunidad de DimAway está en que una persona pueda elegir el comportamiento que necesita, comprobarlo con sus propios monitores y recuperar la imagen fácilmente.

## Qué piden los usuarios

| Caso real | Qué aporta a DimAway |
| --- | --- |
| [Ask Different, escritorio remoto sin encender la pantalla](https://apple.stackexchange.com/questions/60572) | El usuario quiere seguir trabajando por control remoto. Poner la pantalla en reposo le sirve solo hasta que mueve el ratón o escribe. |
| [Ask Different, sesión en curso en un dormitorio](https://apple.stackexchange.com/questions/373801) | Quiere continuar en las ventanas que dejó abiertas sin despertar a su familia. Una sesión distinta en una pantalla virtual perdería ese contexto. |
| [Mac mini conectado a un proyector por HDMI](https://apple.stackexchange.com/questions/259193) | El acceso remoto da una pantalla negra hasta encender el proyector. Es un caso histórico de macOS Sierra. Ilustra por qué hay que probar una conexión nueva con el equipo en el estado en que se dejará. |
| [Mac mini con monitor HDMI y Codex](https://github.com/openai/codex/issues/42911) y [otro caso en Mac mini](https://github.com/openai/codex/issues/42911#issuecomment-5572095498) | Describen reactivaciones periódicas de la pantalla en reposo sin intervención del usuario. Ahorro máximo avisa si macOS comunica una vuelta antes de que venza el temporizador. No atribuye el evento a un proceso concreto ni fuerza otra vez el reposo. |
| [Codex, Mac mini M4 y bloqueo tras el reposo](https://github.com/openai/codex/issues/37231#issuecomment-5250236365) y [Mac mini M2 mediante Compartir Pantalla](https://github.com/openai/codex/issues/33471) | Se describen dificultades para que el agente recupere la sesión y para que una persona retome el control a distancia. Estos casos implican controles de seguridad ajenos a DimAway. Una capa negra no desbloquea macOS. |
| [RustDesk, petición de una salida local o por tiempo](https://github.com/rustdesk/rustdesk/issues/16192) | Si se interrumpe el cliente remoto, el usuario quiere recuperar el Mac. DimAway permite fijar una duración, volver con un gesto en Acceso remoto, pulsar Esc cinco veces en tres segundos en Modo agente o reabrir la app. El temporizador requiere que DimAway siga ejecutándose. |

Son testimonios públicos y reportes de versiones y equipos concretos. Los hilos de GitHub pueden incluir varias intervenciones de la misma persona. No permiten estimar el número de usuarios potenciales ni su disposición a pagar. Tampoco demuestran que un fallo siga presente en versiones posteriores.

## Alternativas que ya existen

Las siguientes capacidades proceden de las descripciones publicadas por sus autores. No se han comprobado en el mismo equipo.

- [BlackoutSignal](https://github.com/is52hertz/BlackoutSignal/tree/b00311409beecab0d5a3e5c56285f33c115ca989) mantiene la señal, cubre los monitores y baja el brillo por DDC/CI. Advierte de posibles problemas en el HDMI integrado de algunos Mac mini.
- [Brightout](https://github.com/in75142354/brightout/tree/2539ca52571918566dda3eecd9ec567bb2e2e8eb) describe un escritorio remoto visible mientras se oscurecen las pantallas locales y ofrece control de brillo por monitor.
- [Auleum](https://github.com/NotoChen/Auleum/tree/56f29100291e5ffa3289e35077bd94e5ecf1cb4c) está orientado a agentes. Describe un método que actúa sobre la salida de color para que las capturas sigan mostrando el escritorio. Requiere validar la compatibilidad con cada sistema de captura y monitor.

## Qué cubre esta versión

- **Trabajo en segundo plano y vuelta remota.** Acceso remoto mantiene la señal, intenta el mínimo verificable en cada monitor y ofrece una recuperación sencilla. El escritorio remoto puede verse negro hasta que se pulse Espacio o se haga doble clic. Al volver, también se recupera la imagen local.
- **Reposo local.** Ahorro máximo solicita el reposo de todas las pantallas. Puede afectar al acceso remoto. Una app, el teclado o el ratón pueden interrumpirlo.
- **Monitores distintos.** Se puede conservar el brillo automático en uno y omitir las consultas en otro. La app muestra qué ha podido verificar sin atribuir el fallo a una pieza concreta.

## Modo agente con Chrome Remote Desktop

En una prueba con un Mac mini y dos monitores se pudo seguir viendo el escritorio remoto mientras ambas pantallas locales estaban oscuras. El doble clic mantuvo la sesión activa. En Acceso remoto, la vista a distancia también quedó negra y el doble clic restauró la imagen. Son resultados de un equipo concreto.

Desde la versión 0.1.7, el aviso de salida se muestra antes y durante la sesión. Pulsa **Esc 5 veces en 3 segundos** desde el teclado local si se pierde la conexión. **Control + Mayúsculas + Espacio** sigue disponible.

El [Modo agente](AGENT.md) intenta mantener el escritorio visible y operable para un agente o una persona remota mientras la salida física permanece oscura. La capa de Acceso remoto puede aparecer en las capturas, recibir los clics del agente o retirarse con un doble clic automático. Un ajuste de gamma aceptado por macOS tampoco demuestra que el panel se vea negro.

Para comprobar su compatibilidad hay que verificar simultáneamente la oscuridad de **cada** pantalla física, una captura legible, un clic en la aplicación correcta y la recuperación tras desconectar y volver a conectar el cliente. Probar primero con temporizador y una persona delante del equipo. No modificar la política de bloqueo de macOS. No usar ninguna de estas funciones como garantía de privacidad.
