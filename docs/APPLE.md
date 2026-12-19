# Abrir DimAway y distribuirla con la firma de Apple

## Si solo quieres instalar la aplicación

Elige **DimAway.dmg** o **DimAway.zip** en [las versiones publicadas](https://github.com/Alexmmarin94/dimaway/releases). Si macOS bloquea la imagen de disco antes de mostrar los iconos, el ZIP permite extraer la misma app directamente en Finder. Arrastra DimAway a **Aplicaciones** y ábrela desde allí. No necesitas una cuenta de desarrollador para usarla. Las notas de cada descarga indican qué firma tiene.

- **Firma local**. Desde la versión 0.1.8 se firma localmente la aplicación y se deja el DMG sin firma externa, como en la 0.1.6. La firma de la app permite comprobar su integridad, pero Apple no ha verificado la identidad del desarrollador. macOS puede bloquear la apertura. Si confías en el origen, sigue las [instrucciones de Apple para abrirla](https://support.apple.com/es-es/102445). Si el sistema indica que el archivo contiene software malicioso o está dañado, detente.
- **Notarizada por Apple**. La app y el DMG llevan la firma de un desarrollador identificado y el comprobante de la revisión automática de Apple. En condiciones normales se pueden abrir directamente desde Finder. macOS puede pedir confirmación por tratarse de una descarga de internet.

Desde la 0.1.9, la ventana del DMG muestra instrucciones en inglés y español. Tras intentar abrir la copia de Aplicaciones, si Apple avisa de que no ha podido verificar la app, pulsa **Listo** y vuelve al DMG. Haz doble clic en **Privacy** para ir a **Ajustes del Sistema → Privacidad y seguridad**. Si macOS pregunta si el enlace «Privacy» puede abrir Ajustes del Sistema, pulsa **Abrir** (*Open*). El enlace solo abre Ajustes. Para autorizar DimAway, si confías en la descarga, busca su nombre y pulsa **Abrir igualmente** (*Open Anyway*). Si el enlace no funciona, puedes llegar a ese mismo panel desde el menú Apple. [Guía paso a paso](ES.md#si-solo-ves-mover-a-la-papelera-y-listo).

Gatekeeper decide qué aviso mostrar. DimAway no puede cambiar sus botones ni concederse permiso para arrancar. Una nueva publicación notarizada no cambia el archivo que ya tienes instalado.

## Si publicas DimAway en GitHub

Para distribuir la app desde GitHub con Developer ID, Apple exige una membresía activa del Apple Developer Program. La notarización es una comprobación automática de seguridad independiente de la revisión de la App Store. Puedes seguir distribuyendo el DMG en GitHub.

### 1. Activa la membresía

Con tu cuenta de Apple y la autenticación de doble factor, entra en [Inscripción en el programa](https://developer.apple.com/programs/enroll/). Si publicas a título personal, elige la opción individual. Revisa qué nombre se mostrará como desarrollador. Apple pide verificar tu identidad, aceptar sus acuerdos y pagar la cuota anual de 99 USD o el precio local que indique al inscribirte. Estas decisiones corresponden al titular. Espera a que la membresía esté activa.

### 2. Crea y guarda el certificado una vez

1. En un Mac de confianza, abre **Xcode → Settings → Apple Accounts** (o **Accounts**). Añade tu cuenta, selecciona el equipo de pago y abre **Manage Certificates**. Como titular, pulsa **+ → Developer ID Application**. Si ya dispones de este certificado y de su clave privada puedes usarlos. [Ayuda de Apple sobre Developer ID](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/).
2. En **Acceso a Llaveros → Inicio de sesión → Mis certificados**, busca **Developer ID Application** de tu equipo. Comprueba que al desplegarlo aparece la clave privada. Selecciona la identidad y usa **Archivo → Exportar ítems**. Guarda el archivo en formato **.p12** con una contraseña única. Conserva una copia segura.
3. En **Atajos** del Mac, crea un atajo local con las acciones **Seleccionar archivo → Codificar con Base64 → Copiar al portapapeles**. Elige codificar sin saltos de línea y, si está disponible, copiar solo en este dispositivo. Ejecútalo sobre el archivo .p12 y pega el resultado directamente en el secreto CSC_LINK del paso siguiente. Sustituye después el contenido del portapapeles. Base64 no protege el archivo. Evita conversores web y gestores de historial del portapapeles.

### 3. Configura los cinco secretos de GitHub

En [Settings → Secrets and variables → Actions](https://github.com/Alexmmarin94/dimaway/settings/secrets/actions) usa **New repository secret** para cada fila. No los añadas como variables públicas. No compartas certificados, claves o contraseñas en el chat, en incidencias ni en el repositorio.

| Nombre exacto del secreto | Valor |
| --- | --- |
| `CSC_LINK` | Contenido Base64 del archivo .p12 protegido, sin prefijo ni ruta de archivo. |
| `CSC_KEY_PASSWORD` | Contraseña que elegiste al exportar el archivo .p12. |
| `APPLE_ID` | Correo electrónico de la cuenta de Apple que hará el envío. |
| `APPLE_APP_SPECIFIC_PASSWORD` | En [account.apple.com](https://account.apple.com/), abre **Inicio de sesión y seguridad → Contraseñas específicas de apps** y crea una para DimAway. Utiliza únicamente esa contraseña específica. |
| `APPLE_TEAM_ID` | Identificador del equipo en [los datos de la membresía](https://developer.apple.com/account/). |

Limita el acceso de escritura al repositorio, protege la rama principal y las etiquetas de publicación y revisa los cambios en los flujos y scripts antes de publicar. Quien pueda cambiar el proceso de firma podría acceder a sus secretos.

### 4. Comprueba la siguiente publicación

Al publicar una nueva etiqueta de versión que empiece por **v**, [GitHub Actions](https://github.com/Alexmmarin94/dimaway/actions/workflows/macos.yml) ejecuta las pruebas. Con los cinco secretos, firma la app con Developer ID, la envía a Apple, adjunta el comprobante, prepara el DMG y repite el proceso para el instalador. Después verifica la descarga preparada y abre una copia de la aplicación.

Si falta parte de la configuración o Apple rechaza el envío, el flujo se detiene. Si los cinco secretos están vacíos, se genera una versión de firma local y se indica en las notas. Las pruebas ordinarias de ramas y propuestas de cambios usan firma local. Para confirmar una publicación oficial, busca **Apple ha notarizado la app y el instalador** en sus notas.

[Notarización de software para macOS](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) · [Flujo de distribución de Apple](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow)
