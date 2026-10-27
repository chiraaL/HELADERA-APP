# Configurar Firebase para Heladera App

La app necesita un proyecto Firebase para compartir la heladera entre los tres
celulares y para enviar las notificaciones push. Esta guía se hace **una sola
vez**.

## Resumen

1. Crear el proyecto en Firebase.
2. Registrar la app Android y descargar `google-services.json`.
3. Habilitar Authentication anónima y Firestore.
4. Desplegar reglas y Cloud Functions.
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

## 7. Instalar dependencias y desplegar

```powershell
cd functions
npm install
cd ..
```

Desplegá reglas y funciones:

```powershell
firebase deploy --only firestore:rules,firestore:indexes,functions
```

> Las Cloud Functions requieren el plan **Blaze**. Tiene una cuota gratuita y
> para este uso familiar el costo debería ser cero o muy bajo.
>
> Si no querés activar Blaze, podés desplegar solo las reglas:
>
> ```powershell
> firebase deploy --only firestore:rules,firestore:indexes
> ```
>
> En ese caso la heladera se sincroniza igual, pero no se envían notificaciones
> push.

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
Copy-Item build/app/outputs/flutter-apk/app-release.apk dist/HeladeraApp-1.2.3.apk
```

## 9. Probar con los tres celulares

Instalá el mismo APK en los tres teléfonos. En cada uno:

1. Abrí la app.
2. Elegí el perfil de esa persona.
3. Aceptá el permiso de notificaciones (Android 13 o superior).

Pruebas recomendadas:

- **Sincronización:** en el celular A agregá `Leche` con cantidad 1. En el
  celular B debería aparecer en pocos segundos.
- **Sin stock:** en el celular B bajá `Leche` a 0. El celular A debería recibir
  una notificación.
- **Compra:** en el celular A entrá a **Faltantes**, tildá `Leche`, elegí 2
  unidades y tocá **Comprado**. El celular B debería recibir la notificación y
  ver el stock en 2.
- **Actividad:** tocá el icono de historial y verificá que figure quién hizo cada
  cambio.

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

1. Verificá que las Functions estén desplegadas:

   ```powershell
   firebase functions:list
   ```

2. Revisá los logs:

   ```powershell
   firebase functions:log
   ```

3. En Firestore, abrí `households/heladera-familia-lorena-horacio-ulises/devices`
   y comprobá que cada celular tenga un documento con `token`.
4. En Android 13+, revisá **Ajustes > Apps > Heladera App > Notificaciones**.
5. Desactivá la optimización de batería para la app si el fabricante demora los
   avisos.
6. Recordá que el celular que originó el cambio no recibe su propia
   notificación: es intencional.

### Error al desplegar Functions por el plan

Activá Blaze en la consola de Firebase o desplegá solo las reglas de Firestore.
La sincronización funciona sin Functions.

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
- Las Cloud Functions usan el Admin SDK y omiten las reglas de Firestore, por eso
  pueden leer los tokens de los dispositivos.
