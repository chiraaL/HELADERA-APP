# Configurar Firebase para Heladera App

La app necesita un proyecto Firebase para compartir la heladera entre los tres
celulares y para enviar las notificaciones push. Esta guía se hace **una sola
vez**.

## Resumen

1. Crear el proyecto en Firebase.
2. Registrar la app Android y descargar `google-services.json`.
3. Habilitar Authentication anónima y Firestore.
4. Desplegar las reglas y elegir relay gratuito o Cloud Functions.
5. Compilar el APK y probar con los tres celulares.

---

## 1. Crear el proyecto

1. Entrá a <https://console.firebase.google.com/> con tu cuenta de Google.
2. Tocá **Agregar proyecto**.
3. Elegí un nombre, por ejemplo `heladera-familia`.
4. Podés desactivar Google Analytics para simplificar.
5. Esperá a que se cree el proyecto.

## 2. Registrar la app Android

1. En la pantalla del proyecto, tocá el icono de Android.
2. Usá exactamente este nombre de paquete:

   ```text
   com.heladera.heladera_app
   ```

3. Elegí un apodo, por ejemplo `Heladera App`.
4. No hace falta SHA-1 para este proyecto.
5. Descargá `google-services.json`.
6. Copialo en:

   ```text
   android/app/google-services.json
   ```

   La ruta tiene que quedar así:

   ```text
   APP HELADERA/
   └── android/
       └── app/
           └── google-services.json
   ```

> Si el paquete no coincide, el build falla con
> `No matching client found for package name`.

## 3. Habilitar Authentication anónima

1. En el menú lateral, entrá a **Authentication**.
2. Tocá **Comenzar**.
3. En **Sign-in method**, habilitá **Anónimo**.
4. Guardá.

La app crea una sesión anónima automáticamente al abrirse. No hay usuario ni
contraseña para la familia.

## 4. Crear Firestore

1. En el menú lateral, entrá a **Firestore Database**.
2. Tocá **Crear base de datos**.
3. Elegí una ubicación cercana, por ejemplo `southamerica-east1` o
   `us-central1`.
4. Empezá en **modo producción**. Las reglas del proyecto ya están preparadas.
5. Esperá a que se cree.

No hace falta crear colecciones a mano: la app crea los documentos cuando se
agrega el primer alimento.

## 5. Instalar Firebase CLI

Necesitás **Node.js 20 LTS** y la CLI de Firebase en la PC.

En Windows, con PowerShell:

```powershell
winget install OpenJS.NodeJS.LTS
```

Cerrá y volvé a abrir la terminal. Verificá:

```powershell
node --version
npm --version
```

Instalá la CLI:

```powershell
npm install -g firebase-tools
firebase --version
```

Iniciá sesión:

```powershell
firebase login
```

## 6. Vincular el proyecto

Desde la carpeta del proyecto:

```powershell
Copy-Item .firebaserc.example .firebaserc
notepad .firebaserc
```

Reemplazá `TU_PROYECTO_FIREBASE` por el ID del proyecto. Lo encontrás en la
consola de Firebase, en **Configuración del proyecto > General > ID del
proyecto**.

También podés vincularlo con la CLI:

```powershell
firebase use --add
```

## 7. Desplegar reglas y elegir el envío de notificaciones

La sincronización y la compra necesitan únicamente las reglas de Firestore:

```powershell
firebase deploy --only firestore:rules,firestore:indexes
```

Para las notificaciones nativas hay dos caminos. Elegí **uno solo**:

### Opción recomendada: relay gratuito en Vercel (sin Blaze)

No requiere tarjeta ni plan Blaze. La app llama al relay y el relay usa FCM.

> En este proyecto el relay ya está desplegado en
> `https://heladera-app-chi.vercel.app/api/notify` y configurado en Firestore.
> Los pasos siguientes son para recrearlo desde cero.

1. Seguí los pasos de [relay/README.md](relay/README.md) para crear la service
   account, desplegar el relay y configurar las variables en Vercel.
2. En Firestore creá el documento
   `households/heladera-familia-lorena-horacio-ulises/config/notifications` con
   `relayUrl` y `relaySecret`.
3. Cerrá y volvé a abrir la app en cada celular.
4. No despliegues las Cloud Functions: se duplicarían los avisos.

### Opción Cloud Functions (requiere Blaze)

```powershell
cd functions
npm install
cd ..
firebase deploy --only firestore:rules,firestore:indexes,functions
```

> Las Cloud Functions requieren el plan **Blaze**. Tiene una cuota gratuita y
> para este uso familiar el costo debería ser cero o muy bajo. Si no querés
> activar Blaze, usá el relay gratuito de la opción anterior.

## 8. Compilar el APK

```powershell
flutter clean
flutter pub get
flutter build apk --release
```

El APK queda en:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Copialo a `dist/` si querés conservar una copia con nombre y versión:

```powershell
Copy-Item build/app/outputs/flutter-apk/app-release.apk dist/HeladeraApp-1.4.0.apk
```

## 9. Probar con los tres celulares

Instalá el mismo APK en los tres teléfonos. En cada uno:

1. Abrí la app.
2. Elegí el perfil de esa persona.
3. Aceptá el permiso de notificaciones (Android 13 o superior).

Para que las notificaciones funcionen, el relay o las Cloud Functions deben
estar configurados. Sin eso, la sincronización y la compra funcionan igual, pero
no hay avisos.

Pruebas recomendadas:

- **Sincronización:** en el celular A agregá `Leche` con el interruptor en
  **Hay**. En el celular B debería aparecer en pocos segundos.
- **Sin stock:** en el celular B pasá `Leche` a **No hay**. El celular A debería
  recibir **Se terminó Leche** en la bandeja de Android, sin el nombre del
  perfil ni menciones al stock.
- **Compra:** en el celular A entrá a **Faltantes**, tildá `Leche` y tocá
  **Comprado**. El celular B debe ver `Leche` en **Hay**, pero **no** debe
  recibir ninguna notificación: solo se avisa cuando un producto se termina.
- **Registro:** tocá el logo de la heladera (o el icono de historial) y verificá
  que figuren los movimientos de los últimos 7 días y quién hizo cada cambio.
- **Fade y pop:** en **En stock**, pasá un producto a **No hay**: la tarjeta debe
  desvanecerse durante 0,5 s y sonar un pop. En otra pestaña debe sonar el pop
  sin fade. El icono de volumen silencia el pop y la preferencia se conserva.

## Problemas frecuentes

### La app muestra “No se pudo conectar”

Revisá que exista `android/app/google-services.json` y que el paquete sea
`com.heladera.heladera_app`. Después de copiarlo, ejecutá:

```powershell
flutter clean
flutter pub get
flutter build apk --release
```

### El build dice “No matching client found for package name”

El `google-services.json` pertenece a otra app Android. Volvé a la consola de
Firebase, registrá la app con el paquete exacto
`com.heladera.heladera_app` y descargá el archivo nuevo.

### No llegan las notificaciones

1. Si usás el relay, verificá en Firestore que
   `households/heladera-familia-lorena-horacio-ulises/config/notifications`
   tenga `relayUrl` y `relaySecret`, y que el secreto coincida con
   `RELAY_SECRET` en Vercel.
2. Revisá los logs del relay en el panel de Vercel o con `vercel logs`.
3. Si usás Cloud Functions, verificá que estén desplegadas y revisá sus logs:

   ```powershell
   firebase functions:list
   firebase functions:log
   ```

4. En Firestore, abrí `households/heladera-familia-lorena-horacio-ulises/devices`
   y comprobá que cada celular tenga un documento con `token`.
5. En Android 13+, revisá **Ajustes > Apps > Heladera App > Notificaciones**.
6. Desactivá la optimización de batería para la app si el fabricante demora los
   avisos.
7. Recordá que el celular que originó el cambio no recibe su propia
   notificación: es intencional.
8. No tengas desplegados a la vez el relay y las Cloud Functions: los avisos se
   duplican.

### Error al desplegar Functions por el plan

No hace falta activar Blaze: usá el relay gratuito de
[relay/README.md](relay/README.md). También podés desplegar solo las reglas de
Firestore; la sincronización y la compra funcionan sin Functions, pero no se
envían avisos hasta configurar el relay.

### La región de las Functions no coincide

En `functions/index.js` se usa `us-central1`. Si tu proyecto está en otra región,
cambiá esta línea y volvé a desplegar:

```js
setGlobalOptions({region: 'us-central1', maxInstances: 10});
```

### Cambiar el ID del hogar

Por defecto es:

```text
heladera-familia-lorena-horacio-ulises
```

Si lo cambiás al compilar:

```powershell
flutter build apk --release --dart-define=HOUSEHOLD_ID=mi-hogar
```

también tenés que cambiar el ID en `firestore.rules` y volver a desplegar las
reglas. Si no, la app no podrá leer ni escribir los datos.

## Seguridad

- La autenticación es anónima: cualquiera que instale el APK puede crear una
  sesión. Las reglas limitan el acceso al ID fijo del hogar, que no es un secreto
  fuerte.
- No publiques esta app en Play Store sin cambiar a cuentas reales y reglas por
  usuario.
- `google-services.json`, `.firebaserc` y las claves de servicio están excluidos
  de Git.
- La service account del relay solo vive en las variables de Vercel. No la subas
  al repositorio ni la incluyas en el APK.
- `relaySecret` es un secreto compartido del hogar. Si se filtra, cambialo en
  Vercel y en Firestore.
- Las Cloud Functions y el relay usan el Admin SDK y omiten las reglas de
  Firestore, por eso pueden leer los tokens de los dispositivos.
